alter table public.baladi_duel_progress
  alter column started_at drop not null,
  alter column started_at drop default;

create or replace function public.baladi_accept_duel_invite(p_user_id uuid, p_invite_id uuid)
returns jsonb
language plpgsql
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_invite public.baladi_duel_invites%rowtype;
  v_match public.baladi_duel_matches%rowtype;
  v_word text;
  v_normalized_word text;
  v_letters text[];
  v_used_words text[] := '{}';
  v_round smallint;
begin
  select * into v_invite from public.baladi_duel_invites where id = p_invite_id for update;
  if not found then raise exception 'درخواست مسابقه پیدا نشد.'; end if;
  if v_invite.recipient_id <> p_user_id then raise exception 'این درخواست برای حساب تو نیست.'; end if;
  if v_invite.status <> 'pending' then raise exception 'این درخواست دیگر فعال نیست.'; end if;
  if v_invite.expires_at < now() then
    update public.baladi_duel_invites set status = 'expired' where id = p_invite_id;
    raise exception 'مهلت این درخواست تمام شده است.';
  end if;
  if exists(select 1 from public.baladi_duel_matches
    where status = 'active' and (player_one in (v_invite.sender_id, p_user_id)
      or player_two in (v_invite.sender_id, p_user_id))) then
    raise exception 'یکی از بازیکنان در حال حاضر مسابقه فعال دارد.';
  end if;

  insert into public.baladi_duel_matches(player_one, player_two, status)
  values(v_invite.sender_id, p_user_id, 'active')
  returning * into v_match;

  for v_round in 1..10 loop
    select word, public.baladi_normalize_persian_word(word)
    into v_word, v_normalized_word
    from public.baladi_game_dictionary
    where char_length(public.baladi_normalize_persian_word(word)) between 3 and 6
      and word !~ '[[:space:]]'
      and position('‌' in word) = 0
      and position('ـ' in word) = 0
      and not (public.baladi_normalize_persian_word(word) = any(v_used_words))
    order by random() limit 1;
    if v_word is null or v_normalized_word is null then
      raise exception 'انتخاب واژه تصادفی برای مسابقه ناموفق بود.';
    end if;
    v_used_words := array_append(v_used_words, v_normalized_word);
    v_letters := regexp_split_to_array(v_normalized_word, '');
    insert into public.baladi_duel_rounds(match_id, round_no, level_number, letters, answers)
    values(v_match.id, v_round, v_round, v_letters, array[v_normalized_word]);
  end loop;

  -- Players' clocks start separately, only when each player opens the match.
  insert into public.baladi_duel_progress(match_id, user_id, current_round, started_at)
  values(v_match.id, v_invite.sender_id, 1, null), (v_match.id, p_user_id, 1, null);

  update public.baladi_duel_invites set status = 'accepted', match_id = v_match.id
  where id = p_invite_id;
  return jsonb_build_object('ok', true, 'match_id', v_match.id, 'round_count', 10, 'status', 'active');
end;
$function$;

create or replace function public.baladi_enter_duel(p_user_id uuid, p_match_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_match public.baladi_duel_matches%rowtype;
  v_started_at timestamptz;
begin
  select * into v_match
  from public.baladi_duel_matches
  where id = p_match_id
  for update;

  if not found or v_match.status <> 'active' then
    raise exception 'این مسابقه فعال نیست.';
  end if;
  if p_user_id not in (v_match.player_one, v_match.player_two) then
    raise exception 'به این مسابقه دسترسی نداری.';
  end if;

  update public.baladi_duel_progress
  set started_at = coalesce(started_at, now())
  where match_id = p_match_id and user_id = p_user_id
    and completed_at is null
  returning started_at into v_started_at;

  if v_started_at is null then
    select started_at into v_started_at
    from public.baladi_duel_progress
    where match_id = p_match_id and user_id = p_user_id;
  end if;
  if v_started_at is null then
    raise exception 'اطلاعات ورود به مسابقه ثبت نشد.';
  end if;

  return jsonb_build_object('ok', true, 'started_at', v_started_at,
    'deadline_at', v_started_at + interval '10 minutes');
end;
$function$;

revoke all on function public.baladi_enter_duel(uuid,uuid) from public, anon, authenticated;
grant execute on function public.baladi_enter_duel(uuid,uuid) to service_role;

create or replace function public.baladi_finalize_duel_match(p_match_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_match public.baladi_duel_matches%rowtype;
  v_one public.baladi_duel_progress%rowtype;
  v_two public.baladi_duel_progress%rowtype;
  v_round_one public.baladi_duel_rounds%rowtype;
  v_round_two public.baladi_duel_rounds%rowtype;
  v_winner uuid;
  v_tie boolean := false;
  v_award_one integer := 0;
  v_award_two integer := 0;
  v_score_one numeric := 0;
  v_score_two numeric := 0;
  v_elapsed_one bigint;
  v_elapsed_two bigint;
  v_deadline_one timestamptz;
  v_deadline_two timestamptz;
begin
  select * into v_match from public.baladi_duel_matches
  where id = p_match_id for update;

  if not found or v_match.status <> 'active' then
    return jsonb_build_object('finalized', false);
  end if;

  select * into v_one from public.baladi_duel_progress
  where match_id = p_match_id and user_id = v_match.player_one for update;
  select * into v_two from public.baladi_duel_progress
  where match_id = p_match_id and user_id = v_match.player_two for update;

  v_elapsed_one := case when v_one.started_at is not null then
    case when v_one.completed_at is not null then v_one.elapsed_ms
    else floor(extract(epoch from (now() - v_one.started_at)) * 1000)::bigint end end;
  v_elapsed_two := case when v_two.started_at is not null then
    case when v_two.completed_at is not null then v_two.elapsed_ms
    else floor(extract(epoch from (now() - v_two.started_at)) * 1000)::bigint end end;
  v_deadline_one := v_one.started_at + interval '10 minutes';
  v_deadline_two := v_two.started_at + interval '10 minutes';

  -- When both players finish, compare their own elapsed times.
  if v_one.completed_at is not null and v_two.completed_at is not null then
    v_tie := abs(v_one.elapsed_ms - v_two.elapsed_ms) <= 1000;
    if not v_tie then
      v_winner := case when v_one.elapsed_ms < v_two.elapsed_ms
        then v_match.player_one else v_match.player_two end;
    end if;

  -- A completed player wins as soon as the opponent's own clock exceeds
  -- that completion time by more than one second.
  elsif v_one.completed_at is not null then
    if v_two.started_at is not null and v_elapsed_two > v_one.elapsed_ms + 1000 then
      v_winner := v_match.player_one;
    else
      return jsonb_build_object(
        'finalized', false, 'waiting', true,
        'remaining_match_seconds', greatest(0, ceil(extract(epoch from (v_deadline_one - now())))::integer),
        'remaining_wait_seconds', case
          when v_two.started_at is null then 600
          else greatest(0, ceil((v_one.elapsed_ms + 1000 - v_elapsed_two)::numeric / 1000)::integer)
        end
      );
    end if;

  elsif v_two.completed_at is not null then
    if v_one.started_at is not null and v_elapsed_one > v_two.elapsed_ms + 1000 then
      v_winner := v_match.player_two;
    else
      return jsonb_build_object(
        'finalized', false, 'waiting', true,
        'remaining_match_seconds', greatest(0, ceil(extract(epoch from (v_deadline_two - now())))::integer),
        'remaining_wait_seconds', case
          when v_one.started_at is null then 600
          else greatest(0, ceil((v_two.elapsed_ms + 1000 - v_elapsed_one)::numeric / 1000)::integer)
        end
      );
    end if;

  -- If neither has finished, each player gets a full ten minutes from their
  -- own first entry. Final progress is compared only after both clocks expire.
  elsif v_one.started_at is null or v_two.started_at is null
     or now() < v_deadline_one or now() < v_deadline_two then
    return jsonb_build_object(
      'finalized', false, 'waiting', true,
      'remaining_match_seconds', case
        when v_one.started_at is null then 600
        else greatest(0, ceil(extract(epoch from (v_deadline_one - now())))::integer)
      end,
      'remaining_wait_seconds', case
        when v_one.started_at is null then 600
        else greatest(0, ceil(extract(epoch from (v_deadline_one - now())))::integer)
      end
    );
  else
    if v_one.current_round > 0 then
      select * into v_round_one from public.baladi_duel_rounds
      where match_id = p_match_id and round_no = v_one.current_round;
      v_score_one := greatest(0, v_one.current_round - 1)
        + case when coalesce(cardinality(v_round_one.answers), 0) > 0
          then least(1::numeric, cardinality(v_one.found_words)::numeric / cardinality(v_round_one.answers)::numeric)
          else 0 end;
    end if;

    if v_two.current_round > 0 then
      select * into v_round_two from public.baladi_duel_rounds
      where match_id = p_match_id and round_no = v_two.current_round;
      v_score_two := greatest(0, v_two.current_round - 1)
        + case when coalesce(cardinality(v_round_two.answers), 0) > 0
          then least(1::numeric, cardinality(v_two.found_words)::numeric / cardinality(v_round_two.answers)::numeric)
          else 0 end;
    end if;

    if v_score_one = v_score_two then
      v_tie := true;
    else
      v_winner := case when v_score_one > v_score_two
        then v_match.player_one else v_match.player_two end;
    end if;
  end if;

  if v_tie then
    v_award_one := 20; v_award_two := 20;
  elsif v_winner = v_match.player_one then
    v_award_one := 50; v_award_two := 5;
  else
    v_award_one := 5; v_award_two := 50;
  end if;

  update public.baladi_duel_matches
  set status = 'completed', winner_id = v_winner, finished_at = now(),
      elapsed_ms_one = case
        when v_one.completed_at is not null then v_one.elapsed_ms
        when v_one.started_at is not null then 600000 else null end,
      elapsed_ms_two = case
        when v_two.completed_at is not null then v_two.elapsed_ms
        when v_two.started_at is not null then 600000 else null end
  where id = p_match_id and status = 'active';

  update public.baladi_game_profiles
  set xp_total = least(499000, coalesce(xp_total, 0) + v_award_one),
      experience_level = least(500, (least(499000, coalesce(xp_total, 0) + v_award_one) / 1000) + 1),
      wins = wins + case when not v_tie and v_winner = v_match.player_one then 1 else 0 end,
      losses = losses + case when not v_tie and v_winner = v_match.player_two then 1 else 0 end,
      updated_at = now()
  where user_id = v_match.player_one;

  update public.baladi_game_profiles
  set xp_total = least(499000, coalesce(xp_total, 0) + v_award_two),
      experience_level = least(500, (least(499000, coalesce(xp_total, 0) + v_award_two) / 1000) + 1),
      wins = wins + case when not v_tie and v_winner = v_match.player_two then 1 else 0 end,
      losses = losses + case when not v_tie and v_winner = v_match.player_one then 1 else 0 end,
      updated_at = now()
  where user_id = v_match.player_two;

  return jsonb_build_object(
    'finalized', true, 'winner_id', v_winner, 'is_draw', v_tie,
    'xp_player_one', v_award_one, 'xp_player_two', v_award_two,
    'score_player_one', v_score_one, 'score_player_two', v_score_two
  );
end;
$function$;

create or replace function public.baladi_duel_state(p_user_id uuid, p_match_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_match public.baladi_duel_matches%rowtype;
  v_progress public.baladi_duel_progress%rowtype;
  v_round public.baladi_duel_rounds%rowtype;
  v_opponent public.baladi_duel_progress%rowtype;
  v_opponent_id uuid;
  v_winner_elapsed bigint;
  v_final jsonb;
  v_remaining integer := 0;
  v_opponent_remaining integer := 0;
  v_elapsed bigint := 0;
  v_wait_remaining integer := 600;
begin
  select * into v_match from public.baladi_duel_matches where id = p_match_id for update;
  if not found then raise exception 'مسابقه پیدا نشد.'; end if;
  if p_user_id not in (v_match.player_one, v_match.player_two) then
    raise exception 'به این مسابقه دسترسی نداری.';
  end if;

  v_final := public.baladi_finalize_duel_match(p_match_id);
  select * into v_match from public.baladi_duel_matches where id = p_match_id;
  select * into v_progress from public.baladi_duel_progress
  where match_id = p_match_id and user_id = p_user_id;
  v_opponent_id := case when p_user_id = v_match.player_one then v_match.player_two else v_match.player_one end;
  select * into v_opponent from public.baladi_duel_progress
  where match_id = p_match_id and user_id = v_opponent_id;

  v_winner_elapsed := case
    when v_match.winner_id = v_match.player_one then v_match.elapsed_ms_one
    when v_match.winner_id = v_match.player_two then v_match.elapsed_ms_two
    else null end;

  if v_progress.started_at is not null then
    v_elapsed := case when v_progress.completed_at is not null then v_progress.elapsed_ms
      else floor(extract(epoch from (now() - v_progress.started_at)) * 1000)::bigint end;
    if v_progress.completed_at is null then
      v_remaining := greatest(0, ceil(extract(epoch from (v_progress.started_at + interval '10 minutes' - now())))::integer);
    end if;
  else
    v_remaining := 600;
  end if;

  if v_opponent.started_at is not null and v_opponent.completed_at is null then
    v_opponent_remaining := greatest(0, ceil(extract(epoch from (v_opponent.started_at + interval '10 minutes' - now())))::integer);
  elsif v_opponent.started_at is null then
    v_opponent_remaining := 600;
  end if;

  if v_progress.completed_at is not null and v_opponent.completed_at is null then
    if v_opponent.started_at is not null then
      v_wait_remaining := greatest(0, ceil((v_progress.elapsed_ms + 1000 - v_elapsed /* replaced below */)::numeric / 1000)::integer);
      v_wait_remaining := greatest(0, ceil((v_progress.elapsed_ms + 1000 -
        floor(extract(epoch from (now() - v_opponent.started_at)) * 1000))::numeric / 1000)::integer);
    else
      v_wait_remaining := 600;
    end if;
  else
    v_wait_remaining := v_remaining;
  end if;

  select * into v_round from public.baladi_duel_rounds
  where match_id = p_match_id and round_no = v_progress.current_round;

  return jsonb_build_object(
    'match_id', p_match_id, 'status', v_match.status, 'winner_id', v_match.winner_id,
    'is_draw', v_match.status = 'completed' and v_match.winner_id is null,
    'opponent_id', v_opponent_id, 'current_round', v_progress.current_round, 'round_count', 10,
    'letters', coalesce(to_jsonb(v_round.letters), '[]'::jsonb),
    'answer_count', coalesce(cardinality(v_round.answers), 0),
    'found_words', to_jsonb(v_progress.found_words),
    'elapsed_ms', v_elapsed, 'winner_elapsed_ms', v_winner_elapsed,
    'hints_used', v_progress.hints_used,
    'player_completed', v_progress.completed_at is not null,
    'waiting_for_opponent', v_match.status = 'active' and v_progress.completed_at is not null,
    'opponent_completed', v_opponent.completed_at is not null,
    'remaining_match_seconds', v_remaining,
    'remaining_wait_seconds', v_wait_remaining,
    'opponent_remaining_seconds', v_opponent_remaining,
    'match_deadline_at', case when v_progress.started_at is not null
      then v_progress.started_at + interval '10 minutes' else null end,
    'my_started_at', v_progress.started_at,
    'opponent_started_at', v_opponent.started_at
  );
end;
$function$;

create or replace function public.baladi_duel_submit_word(p_user_id uuid, p_match_id uuid, p_word text)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_match public.baladi_duel_matches%rowtype;
  v_progress public.baladi_duel_progress%rowtype;
  v_round public.baladi_duel_rounds%rowtype;
  v_word text;
  v_found text[];
  v_elapsed bigint;
  v_next_round smallint;
  v_final jsonb;
  v_xp integer := 0;
begin
  select * into v_match from public.baladi_duel_matches where id = p_match_id for update;
  if not found or v_match.status <> 'active' then raise exception 'این مسابقه فعال نیست.'; end if;
  if p_user_id not in (v_match.player_one, v_match.player_two) then raise exception 'به این مسابقه دسترسی نداری.'; end if;

  v_final := public.baladi_finalize_duel_match(p_match_id);
  if coalesce((v_final->>'finalized')::boolean, false) then
    v_xp := case when coalesce((v_final->>'is_draw')::boolean, false) then 20
      when v_final->>'winner_id' = p_user_id::text then 50 else 5 end;
    return jsonb_build_object('ok', true, 'correct', false, 'round_complete', false, 'match_complete', true,
      'winner_id', v_final->>'winner_id', 'is_draw', coalesce((v_final->>'is_draw')::boolean, false),
      'elapsed_ms', coalesce((select case when v_final->>'winner_id' = v_match.player_one::text then elapsed_ms_one else elapsed_ms_two end from public.baladi_duel_matches where id = p_match_id), 0),
      'xp_awarded', v_xp, 'late_finish', true);
  end if;

  select * into v_progress from public.baladi_duel_progress
  where match_id = p_match_id and user_id = p_user_id for update;
  if not found or v_progress.completed_at is not null then
    raise exception 'پیشرفت این مسابقه قبلاً تمام شده است.';
  end if;
  if v_progress.started_at is null then raise exception 'ابتدا وارد صفحه مسابقه شو.'; end if;
  if now() >= v_progress.started_at + interval '10 minutes' then
    return jsonb_build_object('ok', true, 'correct', false, 'round_complete', false,
      'match_complete', false, 'time_expired', true);
  end if;

  select * into v_round from public.baladi_duel_rounds
  where match_id = p_match_id and round_no = v_progress.current_round;

  select t.answer into v_word
  from unnest(v_round.answers) as t(answer)
  where public.baladi_normalize_persian_word(t.answer) = public.baladi_normalize_persian_word(p_word)
  limit 1;

  if v_word is null then
    return jsonb_build_object('ok', true, 'correct', false, 'round_complete', false, 'match_complete', false);
  end if;
  if v_word = any(v_progress.found_words) then
    return jsonb_build_object('ok', true, 'correct', true, 'already_found', true,
      'round_complete', false, 'match_complete', false, 'found_words', to_jsonb(v_progress.found_words));
  end if;

  v_found := array_append(v_progress.found_words, v_word);
  if cardinality(v_found) >= cardinality(v_round.answers) then
    if v_progress.current_round = 10 then
      v_elapsed := floor(extract(epoch from (now() - v_progress.started_at)) * 1000)::bigint;
      update public.baladi_duel_progress
      set found_words = v_found, completed_at = now(), elapsed_ms = v_elapsed
      where match_id = p_match_id and user_id = p_user_id;

      v_final := public.baladi_finalize_duel_match(p_match_id);
      if coalesce((v_final->>'finalized')::boolean, false) then
        v_xp := case when (v_final->>'is_draw')::boolean then 20
          when v_final->>'winner_id' = p_user_id::text then 50 else 5 end;
        return jsonb_build_object('ok', true, 'correct', true, 'round_complete', true, 'match_complete', true,
          'winner_id', v_final->>'winner_id', 'is_draw', coalesce((v_final->>'is_draw')::boolean, false),
          'elapsed_ms', v_elapsed, 'xp_awarded', v_xp, 'found_words', to_jsonb(v_found));
      end if;
      return jsonb_build_object('ok', true, 'correct', true, 'round_complete', true, 'match_complete', false,
        'waiting_opponent', true, 'elapsed_ms', v_elapsed, 'found_words', to_jsonb(v_found));
    else
      v_next_round := v_progress.current_round + 1;
      update public.baladi_duel_progress
      set current_round = v_next_round, found_words = '{}', hinted_initials = '{}', highlighted_letters = '{}'
      where match_id = p_match_id and user_id = p_user_id;
      return jsonb_build_object('ok', true, 'correct', true, 'round_complete', true,
        'match_complete', false, 'current_round', v_next_round, 'found_words', '[]'::jsonb);
    end if;
  end if;

  update public.baladi_duel_progress set found_words = v_found
  where match_id = p_match_id and user_id = p_user_id;
  return jsonb_build_object('ok', true, 'correct', true, 'already_found', false,
    'round_complete', false, 'match_complete', false, 'found_words', to_jsonb(v_found));
end;
$function$;

create or replace function public.baladi_duel_history(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_match record;
  v_rows jsonb := '[]'::jsonb;
begin
  if p_user_id is null then raise exception 'شناسه بازیکن معتبر نیست.'; end if;

  for v_match in
    select id from public.baladi_duel_matches
    where status = 'active' and (player_one = p_user_id or player_two = p_user_id)
  loop
    perform public.baladi_finalize_duel_match(v_match.id);
  end loop;

  select coalesce(jsonb_agg(item order by started_at desc), '[]'::jsonb)
  into v_rows
  from (
    select m.started_at,
      jsonb_build_object(
        'match_id', m.id, 'status', m.status, 'started_at', m.started_at, 'finished_at', m.finished_at,
        'duration_seconds', case when m.finished_at is not null
          then greatest(0, floor(extract(epoch from (m.finished_at - m.started_at)))::integer) else null end,
        'result', case when m.status <> 'completed' then 'unknown'
          when m.winner_id is null then 'draw' when m.winner_id = p_user_id then 'win' else 'loss' end,
        'opponent_name', coalesce(op.display_name, 'بازیکن'), 'opponent_tag', op.player_tag,
        'opponent_id', case when m.player_one = p_user_id then m.player_two else m.player_one end,
        'my_elapsed_ms', case when m.player_one = p_user_id then m.elapsed_ms_one else m.elapsed_ms_two end,
        'opponent_elapsed_ms', case when m.player_one = p_user_id then m.elapsed_ms_two else m.elapsed_ms_one end,
        'my_started_at', mine.started_at, 'opponent_started_at', other.started_at,
        'my_round', mine.current_round, 'opponent_round', other.current_round,
        'my_completed', mine.completed_at is not null, 'opponent_completed', other.completed_at is not null,
        'my_words_found', cardinality(mine.found_words), 'opponent_words_found', cardinality(other.found_words),
        'my_hints_used', mine.hints_used, 'opponent_hints_used', other.hints_used,
        'round_count', 10,
        'match_type', case
          when exists(select 1 from public.baladi_group_duel_requests gr where gr.match_id = m.id) then 'group_chat'
          when exists(select 1 from public.baladi_duel_invites di where di.match_id = m.id) then 'direct_invite'
          else 'random_matchmaking' end
      ) as item
    from public.baladi_duel_matches m
    left join public.baladi_duel_progress mine on mine.match_id = m.id and mine.user_id = p_user_id
    left join public.baladi_duel_progress other on other.match_id = m.id
      and other.user_id = case when m.player_one = p_user_id then m.player_two else m.player_one end
    left join public.baladi_game_profiles op on op.user_id =
      case when m.player_one = p_user_id then m.player_two else m.player_one end
    where m.player_one = p_user_id or m.player_two = p_user_id
  ) history;
  return v_rows;
end;
$function$;

-- Replace the scheduled finalizer so each player's independent clock is respected.
do $block$
declare v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname = 'baladi-finalize-expired-duels' limit 1;
  if v_job_id is not null then perform cron.unschedule(v_job_id); end if;
  perform cron.schedule(
    'baladi-finalize-expired-duels',
    '* * * * *',
    $cmd$select public.baladi_finalize_duel_match(m.id)
      from public.baladi_duel_matches m
      where m.status = 'active'
        and exists (
          select 1 from public.baladi_duel_progress p
          where p.match_id = m.id and p.started_at is not null
        )$cmd$
  );
end;
$block$;
