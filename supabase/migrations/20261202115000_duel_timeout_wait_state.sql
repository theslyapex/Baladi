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
  v_opponent_remaining integer := 600;
  v_elapsed bigint := 0;
  v_opponent_elapsed bigint := 0;
  v_wait_remaining integer := 600;
  v_player_time_expired boolean := false;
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
      v_player_time_expired := now() >= v_progress.started_at + interval '10 minutes';
    end if;
  else
    v_remaining := 600;
  end if;

  if v_opponent.started_at is not null then
    v_opponent_elapsed := case when v_opponent.completed_at is not null then v_opponent.elapsed_ms
      else floor(extract(epoch from (now() - v_opponent.started_at)) * 1000)::bigint end;
    if v_opponent.completed_at is null then
      v_opponent_remaining := greatest(0, ceil(extract(epoch from (v_opponent.started_at + interval '10 minutes' - now())))::integer);
    end if;
  end if;

  if v_progress.completed_at is not null and v_opponent.completed_at is null then
    if v_opponent.started_at is null then
      v_wait_remaining := 600;
    else
      v_wait_remaining := greatest(0, ceil((v_progress.elapsed_ms + 1000 - v_opponent_elapsed)::numeric / 1000)::integer);
    end if;
  elsif v_player_time_expired and v_opponent.completed_at is null then
    v_wait_remaining := v_opponent_remaining;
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
    'player_time_expired', v_player_time_expired,
    'waiting_for_opponent', v_match.status = 'active'
      and (v_progress.completed_at is not null or v_player_time_expired),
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
