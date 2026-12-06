create or replace function public.baladi_meaning_create_match(
  p_user_id uuid,
  p_opponent_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_match public.baladi_meaning_matches%rowtype;
  v_first uuid;
  v_round smallint;
  v_questions bigint[];
  v_count integer;
  v_user_active integer;
  v_opponent_active integer;
begin
  if p_user_id is null or p_opponent_id is null or p_user_id = p_opponent_id then
    raise exception 'شناسه حریف معتبر نیست.';
  end if;
  if p_user_id::text < p_opponent_id::text then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 71031));
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_opponent_id::text, 71031));
  else
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_opponent_id::text, 71031));
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 71031));
  end if;
  if not exists (select 1 from public.baladi_game_profiles where user_id = p_user_id and is_suspended = false) then
    raise exception 'حساب بازیکن فعال نیست.';
  end if;
  if not exists (select 1 from public.baladi_game_profiles where user_id = p_opponent_id and is_suspended = false) then
    raise exception 'حساب حریف فعال نیست.';
  end if;
  select count(*) into v_count from public.baladi_meaning_questions where is_active = true;
  if v_count < 50 then raise exception 'بانک سؤال برای شروع مسابقه کافی نیست.'; end if;
  select count(*) into v_user_active from public.baladi_meaning_matches
    where status = 'active' and (player_one = p_user_id or player_two = p_user_id);
  select count(*) into v_opponent_active from public.baladi_meaning_matches
    where status = 'active' and (player_one = p_opponent_id or player_two = p_opponent_id);
  if v_user_active >= 5 or v_opponent_active >= 5 then
    raise exception 'ظرفیت مسابقه فعال یکی از بازیکنان تکمیل است.';
  end if;
  if exists (select 1 from public.baladi_meaning_matches where status = 'active'
    and ((player_one = p_user_id and player_two = p_opponent_id)
      or (player_one = p_opponent_id and player_two = p_user_id))) then
    raise exception 'با این بازیکن مسابقه فعال دارید.';
  end if;
  v_first := case when pg_catalog.random() < 0.5 then p_user_id else p_opponent_id end;
  insert into public.baladi_meaning_matches
    (player_one, player_two, status, current_round, active_player_id, turn_started_at, turn_deadline_at)
  values (p_user_id, p_opponent_id, 'active', 1, v_first, pg_catalog.now(), pg_catalog.now() + interval '2 hours')
  returning * into v_match;
  for v_round in 1..10 loop
    select array_agg(q.id order by q.id) into v_questions from (
      select id from public.baladi_meaning_questions where is_active = true
      order by pg_catalog.random() limit 5
    ) q;
    if coalesce(array_length(v_questions, 1), 0) <> 5 then raise exception 'ساخت مجموعه سؤال ناموفق بود.'; end if;
    insert into public.baladi_meaning_rounds(match_id, round_no, question_ids, first_player_id)
      values (v_match.id, v_round, v_questions, v_first);
    insert into public.baladi_meaning_turns(match_id, round_no, user_id, status)
      values (v_match.id, v_round, p_user_id, 'waiting'), (v_match.id, v_round, p_opponent_id, 'waiting');
    v_first := case when v_first = p_user_id then p_opponent_id else p_user_id end;
  end loop;
  return jsonb_build_object('match_id', v_match.id, 'player_one', v_match.player_one,
    'player_two', v_match.player_two, 'first_player_id', v_match.active_player_id,
    'current_round', v_match.current_round, 'turn_deadline_at', v_match.turn_deadline_at,
    'status', v_match.status);
end;
$$;
revoke all on function public.baladi_meaning_create_match(uuid, uuid) from public, anon, authenticated;
grant execute on function public.baladi_meaning_create_match(uuid, uuid) to service_role;
