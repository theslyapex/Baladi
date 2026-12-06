alter table public.baladi_meaning_matches
  add column if not exists rewards_granted_at timestamptz;

create or replace function public.baladi_meaning_grant_result_rewards(p_match_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_match public.baladi_meaning_matches%rowtype;
  v_updated integer;
begin
  update public.baladi_meaning_matches
  set rewards_granted_at = pg_catalog.now()
  where id = p_match_id
    and status in ('completed','forfeit')
    and rewards_granted_at is null
    and cardinality(winner_ids) > 0
  returning * into v_match;

  if not found then
    return pg_catalog.jsonb_build_object('granted',false,'reason','already_granted_or_not_final');
  end if;

  update public.baladi_game_profiles p
  set meaning_wins = p.meaning_wins + case when p.user_id = any(v_match.winner_ids) then 1 else 0 end,
      meaning_losses = p.meaning_losses + case when not (p.user_id = any(v_match.winner_ids)) then 1 else 0 end,
      xp_total = least(499000, p.xp_total + case when p.user_id = any(v_match.winner_ids) then 650 else 100 end),
      experience_level = least(500,greatest(1,floor((least(499000,p.xp_total + case when p.user_id = any(v_match.winner_ids) then 650 else 100 end))::numeric / 1000)::integer + 1)),
      updated_at = pg_catalog.now()
  where p.user_id in (v_match.player_one, v_match.player_two);

  get diagnostics v_updated = row_count;
  if v_updated <> 2 then
    raise exception 'پروفایل هر دو بازیکن برای ثبت پاداش پیدا نشد.';
  end if;

  return pg_catalog.jsonb_build_object('granted',true,'winner_ids',to_jsonb(v_match.winner_ids),'draw',cardinality(v_match.winner_ids)=2);
end;
$function$;

revoke all on function public.baladi_meaning_grant_result_rewards(uuid) from public, anon, authenticated;
grant execute on function public.baladi_meaning_grant_result_rewards(uuid) to service_role;

CREATE OR REPLACE FUNCTION public.baladi_meaning_turn_action(p_user_id uuid, p_match_id uuid, p_action text, p_question_id bigint DEFAULT NULL::bigint, p_option smallint DEFAULT NULL::smallint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_match public.baladi_meaning_matches%rowtype;
  v_turn public.baladi_meaning_turns%rowtype;
  v_round public.baladi_meaning_rounds%rowtype;
  v_question public.baladi_meaning_questions%rowtype;
  v_idx integer;
  v_question_id bigint;
  v_deadline timestamptz;
  v_correct boolean;
  v_points integer := 0;
  v_answers jsonb;
  v_opponent uuid;
  v_next_round smallint;
  v_winners uuid[];
  v_result jsonb;
begin
  if p_user_id is null or p_match_id is null or p_action not in ('start','state','answer') then
    raise exception 'درخواست نوبت معتبر نیست.';
  end if;
  if p_action = 'answer' and (p_question_id is null or p_option is null or p_option < 0 or p_option > 3) then
    raise exception 'پاسخ انتخاب‌شده معتبر نیست.';
  end if;

  select * into v_match
  from public.baladi_meaning_matches
  where id = p_match_id
  for update;

  if not found or (v_match.status <> 'active' and p_action <> 'state')
     or p_user_id not in (v_match.player_one, v_match.player_two) then
    raise exception 'مسابقه فعال یا دسترسی بازیکن معتبر نیست.';
  end if;

  select * into v_turn
  from public.baladi_meaning_turns
  where match_id = p_match_id and round_no = v_match.current_round and user_id = p_user_id
  for update;

  if not found then raise exception 'نوبت این بازیکن پیدا نشد.'; end if;

  if p_action = 'start' then
    if v_match.active_player_id <> p_user_id or v_turn.status <> 'waiting' then
      raise exception 'در حال حاضر نوبت شروع این بازیکن نیست.';
    end if;
    if v_match.turn_deadline_at is not null and pg_catalog.now() > v_match.turn_deadline_at then
      raise exception 'مهلت شروع نوبت به پایان رسیده است.';
    end if;
    update public.baladi_meaning_turns
      set status='active', entered_at=pg_catalog.now(), deadline_at=pg_catalog.now()+interval '2 hours'
      where match_id=p_match_id and round_no=v_match.current_round and user_id=p_user_id;
    update public.baladi_meaning_matches
      set turn_started_at=pg_catalog.now(), turn_deadline_at=pg_catalog.now()+interval '2 hours'
      where id=p_match_id;
    v_turn.status := 'active';
    v_turn.entered_at := pg_catalog.now();
    v_turn.deadline_at := pg_catalog.now()+interval '2 hours';
  elsif p_action = 'answer' and v_turn.status = 'waiting' then
    raise exception 'برای پاسخ‌گویی ابتدا باید نوبت را شروع کنی.';
  end if;

  if p_action = 'answer' and v_turn.status <> 'active' then
    raise exception 'این نوبت دیگر امکان ثبت پاسخ ندارد.';
  end if;

  if v_turn.status not in ('waiting','active','completed','timed_out') then
    raise exception 'وضعیت این نوبت معتبر نیست.';
  end if;

  if v_turn.status = 'active' then
    v_answers := coalesce(v_turn.answers,'[]'::jsonb);
    v_idx := pg_catalog.jsonb_array_length(v_answers);

    while v_idx < 5 loop
      select r.* into v_round from public.baladi_meaning_rounds r
      where r.match_id=p_match_id and r.round_no=v_match.current_round;
      v_question_id := v_round.question_ids[v_idx+1];
      v_deadline := coalesce((v_answers -> (v_idx-1) ->> 'answered_at')::timestamptz, v_turn.entered_at) + interval '20 seconds';

      if p_action = 'answer' and v_idx = pg_catalog.jsonb_array_length(v_answers) then
        if p_question_id <> v_question_id then raise exception 'شناسه سؤال با سؤال فعال مطابقت ندارد.'; end if;
        if pg_catalog.now() > v_deadline then
          v_answers := v_answers || pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object(
            'question_id',v_question_id,'selected_option',null,'is_correct',false,'timed_out',true,'answered_at',v_deadline));
        else
          select * into v_question from public.baladi_meaning_questions where id=v_question_id and is_active=true;
          if not found then raise exception 'سؤال مسابقه در دسترس نیست.'; end if;
          v_correct := p_option = v_question.correct_option;
          v_points := case when v_correct then 1 else 0 end;
          v_answers := v_answers || pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object(
            'question_id',v_question_id,'selected_option',p_option,'is_correct',v_correct,'timed_out',false,'answered_at',pg_catalog.now()));
        end if;
        exit;
      elsif pg_catalog.now() > v_deadline then
        v_answers := v_answers || pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object(
          'question_id',v_question_id,'selected_option',null,'is_correct',false,'timed_out',true,'answered_at',v_deadline));
        v_idx := v_idx + 1;
      else
        exit;
      end if;
    end loop;

    update public.baladi_meaning_turns
      set answers=v_answers, score=pg_catalog.jsonb_array_length(
        (select coalesce(pg_catalog.jsonb_agg(a.value), '[]'::jsonb)
         from pg_catalog.jsonb_array_elements(v_answers) a(value)
         where a.value->>'is_correct'='true'))
      where match_id=p_match_id and round_no=v_match.current_round and user_id=p_user_id
      returning * into v_turn;

    update public.baladi_meaning_matches
      set player_one_score = case when player_one=p_user_id then
            (select coalesce(sum(score),0) from public.baladi_meaning_turns where match_id=p_match_id and user_id=player_one)
          else player_one_score end,
          player_two_score = case when player_two=p_user_id then
            (select coalesce(sum(score),0) from public.baladi_meaning_turns where match_id=p_match_id and user_id=player_two)
          else player_two_score end
      where id=p_match_id;
  end if;

  if v_turn.status='active' and pg_catalog.jsonb_array_length(coalesce(v_turn.answers,'[]'::jsonb)) >= 5 then
    update public.baladi_meaning_turns
      set status='completed', completed_at=pg_catalog.now()
      where match_id=p_match_id and round_no=v_match.current_round and user_id=p_user_id
      returning * into v_turn;

    v_opponent := case when p_user_id=v_match.player_one then v_match.player_two else v_match.player_one end;
    if exists(select 1 from public.baladi_meaning_turns
              where match_id=p_match_id and round_no=v_match.current_round and user_id=v_opponent and status='waiting') then
      update public.baladi_meaning_turns
        set status='waiting', entered_at=null, deadline_at=pg_catalog.now()+interval '2 hours'
        where match_id=p_match_id and round_no=v_match.current_round and user_id=v_opponent;
      update public.baladi_meaning_matches
        set active_player_id=v_opponent, turn_started_at=null, turn_deadline_at=pg_catalog.now()+interval '2 hours'
        where id=p_match_id;
    else
      if v_match.current_round=10 then
        select case
          when player_one_score > player_two_score then array[player_one]
          when player_two_score > player_one_score then array[player_two]
          else array[player_one,player_two]
        end into v_winners
        from public.baladi_meaning_matches where id=p_match_id;
        update public.baladi_meaning_matches
          set status='completed',winner_ids=v_winners,completed_at=pg_catalog.now(),active_player_id=null
          where id=p_match_id;
        perform public.baladi_meaning_grant_result_rewards(p_match_id);
      else
        v_next_round := v_match.current_round+1;
        select first_player_id into v_opponent from public.baladi_meaning_rounds
          where match_id=p_match_id and round_no=v_next_round;
        update public.baladi_meaning_turns
          set status='waiting',entered_at=null,deadline_at=pg_catalog.now()+interval '2 hours'
          where match_id=p_match_id and round_no=v_next_round and user_id=v_opponent;
        update public.baladi_meaning_matches
          set current_round=v_next_round,active_player_id=v_opponent,turn_started_at=null,
              turn_deadline_at=pg_catalog.now()+interval '2 hours'
          where id=p_match_id;
      end if;
    end if;
  end if;

  select jsonb_build_object(
    'match_id',m.id,'status',m.status,'round_no',m.current_round,'active_player_id',m.active_player_id,
    'turn_status',t.status,'score',t.score,'answers',t.answers,
    'player_one_score',m.player_one_score,'player_two_score',m.player_two_score,
    'winner_ids',to_jsonb(m.winner_ids),'completed_at',m.completed_at,
    'rewards_granted_at',m.rewards_granted_at,
    'meaning_wins',(select p.meaning_wins from public.baladi_game_profiles p where p.user_id=p_user_id),
    'meaning_losses',(select p.meaning_losses from public.baladi_game_profiles p where p.user_id=p_user_id),
    'xp_total',(select p.xp_total from public.baladi_game_profiles p where p.user_id=p_user_id),
    'experience_level',(select p.experience_level from public.baladi_game_profiles p where p.user_id=p_user_id),
    'turn_deadline_at',m.turn_deadline_at,
    'question',case when t.status='active' and pg_catalog.jsonb_array_length(t.answers)<5 then
      (select jsonb_build_object('id',q.id,'word',q.word,'options',q.options,
        'question_no',pg_catalog.jsonb_array_length(t.answers)+1,
        'question_deadline_at',coalesce((t.answers -> (pg_catalog.jsonb_array_length(t.answers)-1) ->> 'answered_at')::timestamptz,t.entered_at)+interval '20 seconds')
       from public.baladi_meaning_rounds rr
       join public.baladi_meaning_questions q on q.id=rr.question_ids[pg_catalog.jsonb_array_length(t.answers)+1]
       where rr.match_id=m.id and rr.round_no=m.current_round and q.is_active=true)
      else null end
  ) into v_result
  from public.baladi_meaning_matches m
  join public.baladi_meaning_turns t on t.match_id=m.id and t.round_no=m.current_round and t.user_id=p_user_id
  where m.id=p_match_id;

  return coalesce(v_result, '{}'::jsonb);
end;
$function$;
CREATE OR REPLACE FUNCTION public.baladi_meaning_sweep_expired()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

        perform public.baladi_meaning_grant_result_rewards(v_match.id);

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
      perform public.baladi_meaning_grant_result_rewards(v_match.id);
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
