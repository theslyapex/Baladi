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
        when v_one.started_at is not null then least(600000, coalesce(v_elapsed_one, 600000)) else null end,
      elapsed_ms_two = case
        when v_two.completed_at is not null then v_two.elapsed_ms
        when v_two.started_at is not null then least(600000, coalesce(v_elapsed_two, 600000)) else null end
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
