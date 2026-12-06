create or replace function public.baladi_friend_request(p_user_id uuid, p_target_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_friend public.baladi_meaning_friends%rowtype;
begin
  if p_user_id is null or p_target_id is null or p_user_id = p_target_id then
    return jsonb_build_object('ok', false, 'error', 'شناسه بازیکن معتبر نیست.');
  end if;

  if not exists (
    select 1 from public.baladi_game_profiles
    where user_id = p_user_id and is_suspended = false
  ) then
    return jsonb_build_object('ok', false, 'error', 'حساب شما برای ارسال درخواست دوستی فعال نیست.');
  end if;
  if not exists (
    select 1 from public.baladi_game_profiles
    where user_id = p_target_id and is_suspended = false
  ) then
    return jsonb_build_object('ok', false, 'error', 'این بازیکن در دسترس نیست.');
  end if;

  if p_user_id::text < p_target_id::text then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 81041));
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_target_id::text, 81041));
  else
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_target_id::text, 81041));
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 81041));
  end if;

  select * into v_friend
  from public.baladi_meaning_friends
  where (requester_id = p_user_id and addressee_id = p_target_id)
     or (requester_id = p_target_id and addressee_id = p_user_id)
  order by
    case when status = 'blocked' then 0 when status = 'accepted' then 1 else 2 end,
    case when requester_id = p_user_id then 0 else 1 end
  limit 1
  for update;

  if found then
    if v_friend.status = 'blocked' then
      return jsonb_build_object('ok', false, 'error', 'امکان ارسال درخواست به این بازیکن وجود ندارد.', 'status', 'blocked');
    elsif v_friend.status = 'accepted' then
      return jsonb_build_object('ok', true, 'status', 'accepted', 'friendship_id', v_friend.id);
    elsif v_friend.status = 'pending' then
      return jsonb_build_object(
        'ok', true,
        'status', case when v_friend.requester_id = p_user_id then 'pending_sent' else 'pending_received' end,
        'friendship_id', v_friend.id
      );
    elsif v_friend.requester_id = p_user_id then
      update public.baladi_meaning_friends
      set status = 'pending', created_at = pg_catalog.now(), updated_at = pg_catalog.now()
      where id = v_friend.id;
      return jsonb_build_object('ok', true, 'status', 'pending_sent', 'friendship_id', v_friend.id);
    end if;
  end if;

  insert into public.baladi_meaning_friends(requester_id, addressee_id, status)
  values (p_user_id, p_target_id, 'pending')
  returning * into v_friend;

  return jsonb_build_object('ok', true, 'status', 'pending_sent', 'friendship_id', v_friend.id);
end;
$$;
revoke all on function public.baladi_friend_request(uuid, uuid) from public, anon, authenticated;
grant execute on function public.baladi_friend_request(uuid, uuid) to service_role;
