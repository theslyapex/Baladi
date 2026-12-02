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
  v_winner uuid;
  v_tie boolean := false;
  v_award_one integer := 0;
  v_award_two integer := 0;
begin
  select * into v_match
  from public.baladi_duel_matches
  where id = p_match_id
  for update;

  if not found or v_match.status <> 'active' then
    return jsonb_build_object('finalized', false);
  end if;

  select * into v_one
  from public.baladi_duel_progress
  where match_id = p_match_id and user_id = v_match.player_one
  for update;

  select * into v_two
  from public.baladi_duel_progress
  where match_id = p_match_id and user_id = v_match.player_two
  for update;

  if v_one.completed_at is null and v_two.completed_at is null then
    return jsonb_build_object('finalized', false);
  end if;

  if v_one.completed_at is not null and v_two.completed_at is not null then
    v_tie := abs(v_one.elapsed_ms - v_two.elapsed_ms) <= 1000;
    if not v_tie then
      v_winner := case
        when v_one.elapsed_ms < v_two.elapsed_ms then v_match.player_one
        else v_match.player_two
      end;
    end if;
  else
    -- The second player gets ten full minutes after the first player finishes.
    if coalesce(v_one.completed_at, v_two.completed_at) > now() - interval '10 minutes' then
      return jsonb_build_object('finalized', false, 'waiting', true);
    end if;
    v_winner := case
      when v_one.completed_at is not null then v_match.player_one
      else v_match.player_two
    end;
  end if;

  if v_tie then
    v_award_one := 20;
    v_award_two := 20;
  elsif v_winner = v_match.player_one then
    v_award_one := 50;
    v_award_two := 5;
  else
    v_award_one := 5;
    v_award_two := 50;
  end if;

  update public.baladi_duel_matches
  set status = 'completed',
      winner_id = v_winner,
      finished_at = now(),
      elapsed_ms_one = case when v_one.completed_at is not null then v_one.elapsed_ms else elapsed_ms_one end,
      elapsed_ms_two = case when v_two.completed_at is not null then v_two.elapsed_ms else elapsed_ms_two end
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
    'finalized', true,
    'winner_id', v_winner,
    'is_draw', v_tie,
    'xp_player_one', v_award_one,
    'xp_player_two', v_award_two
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
  v_waiting_deadline timestamptz;
  v_remaining_seconds integer := 0;
begin
  select * into v_match
  from public.baladi_duel_matches
  where id = p_match_id
  for update;

  if not found then
    raise exception 'مسابقه پیدا نشد.';
  end if;
  if p_user_id not in (v_match.player_one, v_match.player_two) then
    raise exception 'به این مسابقه دسترسی نداری.';
  end if;

  v_final := public.baladi_finalize_duel_match(p_match_id);

  select * into v_match
  from public.baladi_duel_matches
  where id = p_match_id;

  select * into v_progress
  from public.baladi_duel_progress
  where match_id = p_match_id and user_id = p_user_id;

  v_opponent_id := case
    when p_user_id = v_match.player_one then v_match.player_two
    else v_match.player_one
  end;

  select * into v_opponent
  from public.baladi_duel_progress
  where match_id = p_match_id and user_id = v_opponent_id;

  v_winner_elapsed := case
    when v_match.winner_id = v_match.player_one then v_match.elapsed_ms_one
    when v_match.winner_id = v_match.player_two then v_match.elapsed_ms_two
    else null
  end;

  if (v_progress.completed_at is null) <> (v_opponent.completed_at is null) then
    v_waiting_deadline := coalesce(v_progress.completed_at, v_opponent.completed_at) + interval '10 minutes';
    v_remaining_seconds := greatest(
      0,
      ceil(extract(epoch from (v_waiting_deadline - now())))::integer
    );
  end if;

  select * into v_round
  from public.baladi_duel_rounds
  where match_id = p_match_id and round_no = v_progress.current_round;

  return jsonb_build_object(
    'match_id', p_match_id,
    'status', v_match.status,
    'winner_id', v_match.winner_id,
    'is_draw', v_match.status = 'completed' and v_match.winner_id is null,
    'opponent_id', v_opponent_id,
    'current_round', v_progress.current_round,
    'round_count', 10,
    'letters', coalesce(to_jsonb(v_round.letters), '[]'::jsonb),
    'answer_count', coalesce(cardinality(v_round.answers), 0),
    'found_words', to_jsonb(v_progress.found_words),
    'elapsed_ms', case
      when v_progress.completed_at is null then floor(extract(epoch from (now() - v_progress.started_at)) * 1000)::bigint
      else v_progress.elapsed_ms
    end,
    'winner_elapsed_ms', v_winner_elapsed,
    'hints_used', v_progress.hints_used,
    'player_completed', v_progress.completed_at is not null,
    'waiting_for_opponent', v_match.status = 'active' and v_progress.completed_at is not null,
    'opponent_completed', v_opponent.completed_at is not null,
    'waiting_deadline_at', v_waiting_deadline,
    'remaining_wait_seconds', v_remaining_seconds
  );
end;
$function$;
