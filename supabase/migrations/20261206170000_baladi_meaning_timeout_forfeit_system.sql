alter table public.baladi_game_profiles
  add column if not exists meaning_wins integer not null default 0,
  add column if not exists meaning_losses integer not null default 0;

create or replace function public.baladi_meaning_sweep_expired()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_match public.baladi_meaning_matches%rowtype;
  v_turn public.baladi_meaning_turns%rowtype;
  v_round public.baladi_meaning_rounds%rowtype;
  v_opponent uuid;
  v_opponent_status text;
  v_missed_count integer;
  v_answer_count integer;
  v_question_id bigint;
  v_answers jsonb;
  v_winners uuid[];
  v_next_round smallint;
  v_processed integer := 0;
  v_missed integer := 0;
  v_forfeits integer := 0;
  v_auto_timed_out integer := 0;
begin
  for v_match in
    select m.*
    from public.baladi_meaning_matches m
    join public.baladi_meaning_turns t
      on t.match_id = m.id
     and t.round_no = m.current_round
     and t.user_id = m.active_player_id
    where m.status = 'active'
      and (
        (t.status = 'waiting' and m.turn_deadline_at is not null and m.turn_deadline_at <= pg_catalog.now())
        or
        (t.status = 'active'
          and t.entered_at is not null
          and coalesce(
            (t.answers -> (pg_catalog.jsonb_array_length(coalesce(t.answers,'[]'::jsonb)) - 1) ->> 'answered_at')::timestamptz,
            t.entered_at
          ) + ((5 - pg_catalog.jsonb_array_length(coalesce(t.answers,'[]'::jsonb))) * interval '20 seconds') <= pg_catalog.now())
      )
    order by m.turn_deadline_at nulls last, m.created_at
    for update of m skip locked
    limit 100
  loop
    select * into v_turn
    from public.baladi_meaning_turns
    where match_id = v_match.id
      and round_no = v_match.current_round
      and user_id = v_match.active_player_id
    for update;

    if not found then
      continue;
    end if;

    v_opponent := case
      when v_match.active_player_id = v_match.player_one then v_match.player_two
      else v_match.player_one
    end;

    if v_turn.status = 'waiting' then
      v_missed_count := case
        when v_turn.user_id = v_match.player_one then v_match.player_one_missed_turns + 1
        else v_match.player_two_missed_turns + 1
      end;

      select * into v_round
      from public.baladi_meaning_rounds
      where match_id = v_match.id and round_no = v_match.current_round;

      v_answers := '[]'::jsonb;
      for v_question_id in
        select unnest(v_round.question_ids)
      loop
        v_answers := v_answers || pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object(
          'question_id', v_question_id,
          'selected_option', null,
          'is_correct', false,
          'timed_out', true,
          'missed_turn', true,
          'answered_at', v_match.turn_deadline_at
        ));
      end loop;

      update public.baladi_meaning_turns
      set status = 'timed_out',
          score = 0,
          answers = v_answers,
          missed_turns = missed_turns + 1,
          completed_at = pg_catalog.now()
      where match_id = v_match.id
        and round_no = v_match.current_round
        and user_id = v_turn.user_id;

      update public.baladi_meaning_matches
      set player_one_missed_turns = case when v_turn.user_id = player_one then v_missed_count else player_one_missed_turns end,
          player_two_missed_turns = case when v_turn.user_id = player_two then v_missed_count else player_two_missed_turns end
      where id = v_match.id;

      v_missed := v_missed + 1;

      if v_missed_count >= 2 then
        update public.baladi_meaning_matches
        set status = 'forfeit',
            winner_ids = array[v_opponent],
            completed_at = pg_catalog.now(),
            active_player_id = null,
            turn_started_at = null,
            turn_deadline_at = null
        where id = v_match.id and status = 'active';

        update public.baladi_game_profiles
        set meaning_wins = meaning_wins + 1,
            xp_total = least(499000, xp_total + 650),
            experience_level = least(500, greatest(1, floor((least(499000, xp_total + 650))::numeric / 1000)::integer + 1)),
            updated_at = pg_catalog.now()
        where user_id = v_opponent;

        update public.baladi_game_profiles
        set meaning_losses = meaning_losses + 1,
            xp_total = least(499000, xp_total + 100),
            experience_level = least(500, greatest(1, floor((least(499000, xp_total + 100))::numeric / 1000)::integer + 1)),
            updated_at = pg_catalog.now()
        where user_id = v_turn.user_id;

        v_forfeits := v_forfeits + 1;
        v_processed := v_processed + 1;
        continue;
      end if;
    elsif v_turn.status = 'active' then
      select * into v_round
      from public.baladi_meaning_rounds
      where match_id = v_match.id and round_no = v_match.current_round;

      v_answers := coalesce(v_turn.answers, '[]'::jsonb);
      v_answer_count := pg_catalog.jsonb_array_length(v_answers);

      for v_question_id in
        select qid
        from unnest(v_round.question_ids) with ordinality as q(qid, ord_no)
        where ord_no > v_answer_count
        order by ord_no
      loop
        v_answer_count := v_answer_count + 1;
        v_answers := v_answers || pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object(
          'question_id', v_question_id,
          'selected_option', null,
          'is_correct', false,
          'timed_out', true,
          'answered_at', coalesce(
            (v_answers -> (pg_catalog.jsonb_array_length(v_answers) - 1) ->> 'answered_at')::timestamptz,
            v_turn.entered_at
          ) + interval '20 seconds'
        ));
      end loop;

      update public.baladi_meaning_turns
      set status = 'timed_out',
          answers = v_answers,
          score = (
            select count(*)::smallint
            from pg_catalog.jsonb_array_elements(v_answers) a(value)
            where a.value ->> 'is_correct' = 'true'
          ),
          completed_at = pg_catalog.now()
      where match_id = v_match.id
        and round_no = v_match.current_round
        and user_id = v_turn.user_id;

      v_auto_timed_out := v_auto_timed_out + 1;
    else
      continue;
    end if;

    select status into v_opponent_status
    from public.baladi_meaning_turns
    where match_id = v_match.id
      and round_no = v_match.current_round
      and user_id = v_opponent
    for update;

    if v_opponent_status = 'waiting' then
      update public.baladi_meaning_turns
      set deadline_at = pg_catalog.now() + interval '2 hours'
      where match_id = v_match.id
        and round_no = v_match.current_round
        and user_id = v_opponent;

      update public.baladi_meaning_matches
      set active_player_id = v_opponent,
          turn_started_at = null,
          turn_deadline_at = pg_catalog.now() + interval '2 hours'
      where id = v_match.id;
    elsif v_match.current_round < 10 then
      v_next_round := v_match.current_round + 1;

      select first_player_id into v_opponent
      from public.baladi_meaning_rounds
      where match_id = v_match.id and round_no = v_next_round;

      update public.baladi_meaning_turns
      set status = 'waiting',
          entered_at = null,
          deadline_at = pg_catalog.now() + interval '2 hours'
      where match_id = v_match.id
        and round_no = v_next_round
        and user_id = v_opponent;

      update public.baladi_meaning_matches
      set current_round = v_next_round,
          active_player_id = v_opponent,
          turn_started_at = null,
          turn_deadline_at = pg_catalog.now() + interval '2 hours'
      where id = v_match.id;
    else
      select case
        when player_one_score > player_two_score then array[player_one]
        when player_two_score > player_one_score then array[player_two]
        else array[player_one, player_two]
      end into v_winners
      from public.baladi_meaning_matches
      where id = v_match.id;

      update public.baladi_meaning_matches
      set status = 'completed',
          winner_ids = v_winners,
          completed_at = pg_catalog.now(),
          active_player_id = null,
          turn_started_at = null,
          turn_deadline_at = null
      where id = v_match.id;
    end if;

    v_processed := v_processed + 1;
  end loop;

  return pg_catalog.jsonb_build_object(
    'processed_matches', v_processed,
    'missed_turns', v_missed,
    'auto_timed_out_turns', v_auto_timed_out,
    'forfeits', v_forfeits
  );
end;
$function$;

revoke all on function public.baladi_meaning_sweep_expired() from public, anon, authenticated;
grant execute on function public.baladi_meaning_sweep_expired() to service_role;

do $schedule$
declare
  v_job_id bigint;
begin
  for v_job_id in
    select jobid from cron.job where jobname = 'baladi-meaning-timeout-sweep'
  loop
    perform cron.unschedule(v_job_id);
  end loop;

  perform cron.schedule(
    'baladi-meaning-timeout-sweep',
    '* * * * *',
    'select public.baladi_meaning_sweep_expired();'
  );
end;
$schedule$;
