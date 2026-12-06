drop function public.baladi_meaning_turn_action(uuid,uuid,text,bigint,smallint);
create table if not exists public.baladi_meaning_hint_uses (
 id bigint generated always as identity primary key,
 match_id uuid not null references public.baladi_meaning_matches(id) on delete cascade,
 round_no smallint not null,
 user_id uuid not null,
 question_id bigint not null references public.baladi_meaning_questions(id),
 hint_type text not null check (hint_type in ('remove_two','double','skip')),
 available_option_indexes jsonb not null default '[]'::jsonb,
 charged_coins integer not null default 0,
 charged_diamonds integer not null default 0,
 created_at timestamptz not null default now(),
 unique(match_id,round_no,user_id,question_id,hint_type)
);
alter table public.baladi_meaning_hint_uses enable row level security;
revoke all on public.baladi_meaning_hint_uses from public,anon,authenticated;
grant select,insert,update,delete on public.baladi_meaning_hint_uses to service_role;
create or replace function public.baladi_meaning_use_hint(p_user_id uuid,p_match_id uuid,p_question_id bigint,p_hint_type text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_match public.baladi_meaning_matches%rowtype;
 v_turn public.baladi_meaning_turns%rowtype;
 v_question public.baladi_meaning_questions%rowtype;
 v_existing public.baladi_meaning_hint_uses%rowtype;
 v_idx integer;
 v_question_id bigint;
 v_deadline timestamptz;
 v_other smallint;
 v_options jsonb;
 v_coins integer;
 v_diamonds integer;
 v_coin_cost integer:=0;
 v_diamond_cost integer:=0;
begin
 if p_user_id is null or p_match_id is null or p_question_id is null or p_hint_type not in ('remove_two','double','skip') then
  raise exception 'درخواست راهنما معتبر نیست.';
 end if;
 select * into v_match from public.baladi_meaning_matches where id=p_match_id for update;
 if not found or v_match.status<>'active' or v_match.active_player_id<>p_user_id then
  raise exception 'در حال حاضر نوبت فعال تو نیست.';
 end if;
 select * into v_turn from public.baladi_meaning_turns
 where match_id=p_match_id and round_no=v_match.current_round and user_id=p_user_id for update;
 if not found or v_turn.status<>'active' then raise exception 'ابتدا نوبت خودت را شروع کن.'; end if;
 v_idx:=pg_catalog.jsonb_array_length(coalesce(v_turn.answers,'[]'::jsonb));
 if v_idx>=5 then raise exception 'این نوبت تمام شده است.'; end if;
 select question_ids[v_idx+1] into v_question_id from public.baladi_meaning_rounds
 where match_id=p_match_id and round_no=v_match.current_round;
 if v_question_id is distinct from p_question_id then raise exception 'این سؤال دیگر فعال نیست.'; end if;
 v_deadline:=coalesce((v_turn.answers -> (v_idx-1) ->> 'answered_at')::timestamptz,v_turn.entered_at)+interval '20 seconds';
 if pg_catalog.now()>v_deadline then raise exception 'زمان پاسخ این سؤال تمام شده است.'; end if;
 select * into v_question from public.baladi_meaning_questions where id=p_question_id and is_active=true;
 if not found then raise exception 'سؤال در دسترس نیست.'; end if;
 select * into v_existing from public.baladi_meaning_hint_uses
 where match_id=p_match_id and round_no=v_match.current_round and user_id=p_user_id
 and question_id=p_question_id and hint_type=p_hint_type;
 if found then
  return pg_catalog.jsonb_build_object('ok',true,'already_used',true,'hint_type',p_hint_type,
   'available_option_indexes',v_existing.available_option_indexes,
   'correct_option',case when p_hint_type='skip' then v_question.correct_option else null end,
   'coins', (select coins from public.baladi_game_profiles where user_id=p_user_id),
   'diamonds',(select diamonds from public.baladi_game_profiles where user_id=p_user_id));
 end if;
 if p_hint_type='remove_two' then v_coin_cost:=150;
 elsif p_hint_type='double' then v_coin_cost:=250;
 else v_diamond_cost:=1;
 end if;
 update public.baladi_game_profiles
 set coins=coins-v_coin_cost,diamonds=diamonds-v_diamond_cost,updated_at=pg_catalog.now()
 where user_id=p_user_id and coins>=v_coin_cost and diamonds>=v_diamond_cost
 returning coins,diamonds into v_coins,v_diamonds;
 if not found then
  if v_coin_cost>0 then raise exception 'سکهٔ کافی برای استفاده از این راهنما نداری.'; end if;
  raise exception 'برای استفاده از این راهنما حداقل ۱ الماس لازم است.';
 end if;
 if p_hint_type='remove_two' then
  v_other:=floor(pg_catalog.random()*4)::smallint;
  while v_other=v_question.correct_option loop v_other:=floor(pg_catalog.random()*4)::smallint; end loop;
  v_options:=pg_catalog.jsonb_build_array(v_question.correct_option,v_other);
 elsif p_hint_type='double' then
  v_options:='[0,1,2,3]'::jsonb;
 else
  v_options:=pg_catalog.jsonb_build_array(v_question.correct_option);
 end if;
 insert into public.baladi_meaning_hint_uses(match_id,round_no,user_id,question_id,hint_type,available_option_indexes,charged_coins,charged_diamonds)
 values(p_match_id,v_match.current_round,p_user_id,p_question_id,p_hint_type,v_options,v_coin_cost,v_diamond_cost);
 return pg_catalog.jsonb_build_object('ok',true,'already_used',false,'hint_type',p_hint_type,
  'available_option_indexes',v_options,
  'correct_option',case when p_hint_type='skip' then v_question.correct_option else null end,
  'coins',v_coins,'diamonds',v_diamonds);
end;
$function$;
revoke all on function public.baladi_meaning_use_hint(uuid,uuid,bigint,text) from public,anon,authenticated;
grant execute on function public.baladi_meaning_use_hint(uuid,uuid,bigint,text) to service_role;
CREATE OR REPLACE FUNCTION public.baladi_meaning_turn_action(p_user_id uuid, p_match_id uuid, p_action text, p_question_id bigint DEFAULT NULL::bigint, p_option smallint DEFAULT NULL::smallint, p_option2 smallint DEFAULT NULL::smallint)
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
  if p_action = 'answer' and (p_question_id is null or p_option is null or p_option < 0 or p_option > 3 or (p_option2 is not null and (p_option2 < 0 or p_option2 > 3 or p_option2 = p_option))) then
    raise exception 'پاسخ انتخاب‌شده معتبر نیست.';
  end if;

  if p_action = 'answer' and p_option2 is not null and not exists (
    select 1 from public.baladi_meaning_hint_uses h
    where h.match_id=p_match_id and h.round_no=(select m.current_round from public.baladi_meaning_matches m where m.id=p_match_id)
      and h.user_id=p_user_id and h.question_id=p_question_id and h.hint_type='double'
  ) then raise exception 'برای انتخاب دو گزینه ابتدا راهنمای مربوط را فعال کن.'; end if;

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
          v_correct := (p_option = v_question.correct_option) or coalesce(p_option2 = v_question.correct_option, false);
          v_points := case when v_correct then 1 else 0 end;
          v_answers := v_answers || pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object(
            'question_id',v_question_id,'selected_option',p_option,'selected_option2',p_option2,'is_correct',v_correct,'timed_out',false,'answered_at',pg_catalog.now()));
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
$function$

revoke all on function public.baladi_meaning_turn_action(uuid,uuid,text,bigint,smallint,smallint) from public,anon,authenticated;
grant execute on function public.baladi_meaning_turn_action(uuid,uuid,text,bigint,smallint,smallint) to service_role;
