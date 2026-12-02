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

  if v_one.completed_at is not null and v_two.completed_at is not null then
    v_tie := abs(v_one.elapsed_ms - v_two.elapsed_ms) <= 1000;
    if not v_tie then
      v_winner := case when v_one.elapsed_ms < v_two.elapsed_ms then v_match.player_one else v_match.player_two end;
    end if;
  elsif now() < v_match.started_at + interval '10 minutes' then
    return jsonb_build_object(
      'finalized', false,
      'waiting', true,
      'remaining_match_seconds', greatest(0, ceil(extract(epoch from (v_match.started_at + interval '10 minutes' - now())))::integer)
    );
  else
    -- At the hard ten-minute deadline, rank unfinished players by completed rounds
    -- and then by the fraction of words found in their current round.
    if v_one.completed_at is not null then
      v_score_one := 10;
    elsif v_one.current_round > 0 then
      select * into v_round_one from public.baladi_duel_rounds
      where match_id = p_match_id and round_no = v_one.current_round;
      v_score_one := greatest(0, v_one.current_round - 1)
        + case when coalesce(cardinality(v_round_one.answers), 0) > 0
          then least(1::numeric, cardinality(v_one.found_words)::numeric / cardinality(v_round_one.answers)::numeric)
          else 0 end;
    end if;

    if v_two.completed_at is not null then
      v_score_two := 10;
    elsif v_two.current_round > 0 then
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
      v_winner := case when v_score_one > v_score_two then v_match.player_one else v_match.player_two end;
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
  set status='completed', winner_id=v_winner, finished_at=now(),
      elapsed_ms_one=case when v_one.completed_at is not null then v_one.elapsed_ms else elapsed_ms_one end,
      elapsed_ms_two=case when v_two.completed_at is not null then v_two.elapsed_ms else elapsed_ms_two end
  where id=p_match_id and status='active';

  update public.baladi_game_profiles
  set xp_total=least(499000,coalesce(xp_total,0)+v_award_one),
      experience_level=least(500,(least(499000,coalesce(xp_total,0)+v_award_one)/1000)+1),
      wins=wins+case when not v_tie and v_winner=v_match.player_one then 1 else 0 end,
      losses=losses+case when not v_tie and v_winner=v_match.player_two then 1 else 0 end,
      updated_at=now()
  where user_id=v_match.player_one;

  update public.baladi_game_profiles
  set xp_total=least(499000,coalesce(xp_total,0)+v_award_two),
      experience_level=least(500,(least(499000,coalesce(xp_total,0)+v_award_two)/1000)+1),
      wins=wins+case when not v_tie and v_winner=v_match.player_two then 1 else 0 end,
      losses=losses+case when not v_tie and v_winner=v_match.player_one then 1 else 0 end,
      updated_at=now()
  where user_id=v_match.player_two;

  return jsonb_build_object(
    'finalized',true,'winner_id',v_winner,'is_draw',v_tie,
    'xp_player_one',v_award_one,'xp_player_two',v_award_two,
    'score_player_one',v_score_one,'score_player_two',v_score_two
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
begin
  select * into v_match from public.baladi_duel_matches where id=p_match_id for update;
  if not found then raise exception 'مسابقه پیدا نشد.'; end if;
  if p_user_id not in (v_match.player_one,v_match.player_two) then raise exception 'به این مسابقه دسترسی نداری.'; end if;

  v_final := public.baladi_finalize_duel_match(p_match_id);
  select * into v_match from public.baladi_duel_matches where id=p_match_id;
  select * into v_progress from public.baladi_duel_progress where match_id=p_match_id and user_id=p_user_id;
  v_opponent_id := case when p_user_id=v_match.player_one then v_match.player_two else v_match.player_one end;
  select * into v_opponent from public.baladi_duel_progress where match_id=p_match_id and user_id=v_opponent_id;

  v_winner_elapsed := case
    when v_match.winner_id=v_match.player_one then v_match.elapsed_ms_one
    when v_match.winner_id=v_match.player_two then v_match.elapsed_ms_two
    else null end;

  if v_match.status='active' then
    v_remaining := greatest(0,ceil(extract(epoch from (v_match.started_at + interval '10 minutes' - now())))::integer);
  end if;

  select * into v_round from public.baladi_duel_rounds
  where match_id=p_match_id and round_no=v_progress.current_round;

  return jsonb_build_object(
    'match_id',p_match_id,'status',v_match.status,'winner_id',v_match.winner_id,
    'is_draw',v_match.status='completed' and v_match.winner_id is null,
    'opponent_id',v_opponent_id,'current_round',v_progress.current_round,'round_count',10,
    'letters',coalesce(to_jsonb(v_round.letters),'[]'::jsonb),
    'answer_count',coalesce(cardinality(v_round.answers),0),
    'found_words',to_jsonb(v_progress.found_words),
    'elapsed_ms',case when v_progress.completed_at is null then floor(extract(epoch from (now()-v_progress.started_at))*1000)::bigint else v_progress.elapsed_ms end,
    'winner_elapsed_ms',v_winner_elapsed,'hints_used',v_progress.hints_used,
    'player_completed',v_progress.completed_at is not null,
    'waiting_for_opponent',v_match.status='active' and v_progress.completed_at is not null,
    'opponent_completed',v_opponent.completed_at is not null,
    'remaining_match_seconds',v_remaining,
    'match_deadline_at',v_match.started_at + interval '10 minutes'
  );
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

  -- Ensure any overdue match is finalized before history is returned.
  for v_match in
    select id from public.baladi_duel_matches
    where status='active' and started_at <= now()-interval '10 minutes'
      and (player_one=p_user_id or player_two=p_user_id)
  loop
    perform public.baladi_finalize_duel_match(v_match.id);
  end loop;

  select coalesce(jsonb_agg(item order by started_at desc),'[]'::jsonb)
  into v_rows
  from (
    select
      m.started_at,
      jsonb_build_object(
        'match_id',m.id,'status',m.status,'started_at',m.started_at,'finished_at',m.finished_at,
        'duration_seconds',case when m.finished_at is not null then greatest(0,floor(extract(epoch from (m.finished_at-m.started_at)))::integer) else null end,
        'result',case when m.status<>'completed' then 'unknown' when m.winner_id is null then 'draw' when m.winner_id=p_user_id then 'win' else 'loss' end,
        'opponent_name',coalesce(op.display_name,'بازیکن'),
        'opponent_tag',op.player_tag,
        'opponent_id',case when m.player_one=p_user_id then m.player_two else m.player_one end,
        'my_elapsed_ms',case when m.player_one=p_user_id then m.elapsed_ms_one else m.elapsed_ms_two end,
        'opponent_elapsed_ms',case when m.player_one=p_user_id then m.elapsed_ms_two else m.elapsed_ms_one end,
        'my_round',mine.current_round,'opponent_round',other.current_round,
        'my_completed',mine.completed_at is not null,'opponent_completed',other.completed_at is not null,
        'my_words_found',cardinality(mine.found_words),'opponent_words_found',cardinality(other.found_words),
        'my_hints_used',mine.hints_used,'opponent_hints_used',other.hints_used,
        'round_count',10,
        'match_type',case when exists(select 1 from public.baladi_group_duel_requests gr where gr.match_id=m.id) then 'group_chat'
          when exists(select 1 from public.baladi_duel_invites di where di.match_id=m.id) then 'direct_invite'
          else 'random_matchmaking' end
      ) as item
    from public.baladi_duel_matches m
    left join public.baladi_duel_progress mine on mine.match_id=m.id and mine.user_id=p_user_id
    left join public.baladi_duel_progress other on other.match_id=m.id and other.user_id=case when m.player_one=p_user_id then m.player_two else m.player_one end
    left join public.baladi_game_profiles op on op.user_id=case when m.player_one=p_user_id then m.player_two else m.player_one end
    where m.player_one=p_user_id or m.player_two=p_user_id
  ) history;
  return v_rows;
end;
$function$;

revoke all on function public.baladi_duel_history(uuid) from public, anon, authenticated;
grant execute on function public.baladi_duel_history(uuid) to service_role;

do $$
begin
  if exists(select 1 from cron.job where jobname='baladi-finalize-expired-duels') then
    perform cron.unschedule('baladi-finalize-expired-duels');
  end if;
  perform cron.schedule(
    'baladi-finalize-expired-duels',
    '* * * * *',
    $job$select public.baladi_finalize_duel_match(id) from public.baladi_duel_matches where status='active' and started_at <= now()-interval '10 minutes';$job$
  );
end $$;
