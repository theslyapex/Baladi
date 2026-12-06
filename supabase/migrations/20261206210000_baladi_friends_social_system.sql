-- Friends and private chat hardening for Baladi.
alter table public.baladi_friend_messages
  add column if not exists read_at timestamptz;

create index if not exists baladi_meaning_friends_requester_status
  on public.baladi_meaning_friends(requester_id, status, created_at desc);
create index if not exists baladi_friend_messages_unread
  on public.baladi_friend_messages(friendship_id, sender_id, read_at)
  where read_at is null;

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

  if p_user_id::text < p_target_id::text then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 81041));
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_target_id::text, 81041));
  else
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_target_id::text, 81041));
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 81041));
  end if;

  if not exists (
    select 1 from public.baladi_game_profiles
    where user_id = p_target_id and is_suspended = false
  ) then
    return jsonb_build_object('ok', false, 'error', 'این بازیکن در دسترس نیست.');
  end if;

  select * into v_friend
  from public.baladi_meaning_friends
  where (requester_id = p_user_id and addressee_id = p_target_id)
     or (requester_id = p_target_id and addressee_id = p_user_id)
  order by case when status = 'blocked' then 0 when status = 'accepted' then 1 else 2 end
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

create or replace function public.baladi_friend_respond(
  p_user_id uuid, p_friendship_id uuid, p_accept boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_friend public.baladi_meaning_friends%rowtype;
begin
  select * into v_friend
  from public.baladi_meaning_friends
  where id = p_friendship_id
  for update;

  if not found or v_friend.addressee_id <> p_user_id or v_friend.status <> 'pending' then
    return jsonb_build_object('ok', false, 'error', 'این درخواست دوستی دیگر معتبر نیست.');
  end if;

  update public.baladi_meaning_friends
  set status = case when p_accept then 'accepted' else 'declined' end,
      updated_at = pg_catalog.now()
  where id = p_friendship_id;

  return jsonb_build_object(
    'ok', true,
    'status', case when p_accept then 'accepted' else 'declined' end,
    'friendship_id', p_friendship_id
  );
end;
$$;

create or replace function public.baladi_friend_remove(p_user_id uuid, p_friendship_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_deleted integer;
begin
  delete from public.baladi_meaning_friends
  where id = p_friendship_id
    and status = 'accepted'
    and (requester_id = p_user_id or addressee_id = p_user_id);
  get diagnostics v_deleted = row_count;
  if v_deleted = 0 then
    return jsonb_build_object('ok', false, 'error', 'دوستی موردنظر پیدا نشد.');
  end if;
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.baladi_friend_message_send(
  p_user_id uuid, p_friendship_id uuid, p_body text default null, p_sticker_id text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_message public.baladi_friend_messages%rowtype;
  v_clean_body text := nullif(pg_catalog.btrim(coalesce(p_body, '')), '');
begin
  if not exists (
    select 1 from public.baladi_meaning_friends
    where id = p_friendship_id and status = 'accepted'
      and (requester_id = p_user_id or addressee_id = p_user_id)
  ) then
    return jsonb_build_object('ok', false, 'error', 'فقط دوستان تأییدشده می‌توانند پیام بفرستند.');
  end if;

  if v_clean_body is null and nullif(p_sticker_id, '') is null then
    return jsonb_build_object('ok', false, 'error', 'متن یا استیکری برای ارسال انتخاب نشده است.');
  end if;
  if v_clean_body is not null and pg_catalog.char_length(v_clean_body) > 1000 then
    return jsonb_build_object('ok', false, 'error', 'متن پیام حداکثر ۱۰۰۰ نویسه است.');
  end if;

  if nullif(p_sticker_id, '') is not null and not exists (
    select 1
    from public.baladi_user_cosmetics uc
    join public.baladi_cosmetic_catalog cc on cc.id = uc.cosmetic_id
    where uc.user_id = p_user_id
      and uc.cosmetic_id = p_sticker_id
      and cc.kind = 'sticker'
      and cc.is_active = true
  ) then
    return jsonb_build_object('ok', false, 'error', 'برای ارسال این استیکر باید آن را از فروشگاه تهیه کرده باشی.');
  end if;

  insert into public.baladi_friend_messages(friendship_id, sender_id, body, sticker_id)
  values (p_friendship_id, p_user_id, v_clean_body, nullif(p_sticker_id, ''))
  returning * into v_message;

  return jsonb_build_object(
    'ok', true,
    'message', jsonb_build_object(
      'id', v_message.id,
      'friendship_id', v_message.friendship_id,
      'sender_id', v_message.sender_id,
      'body', v_message.body,
      'sticker_id', v_message.sticker_id,
      'created_at', v_message.created_at,
      'read_at', v_message.read_at
    )
  );
end;
$$;

revoke all on function public.baladi_friend_request(uuid, uuid) from public, anon, authenticated;
revoke all on function public.baladi_friend_respond(uuid, uuid, boolean) from public, anon, authenticated;
revoke all on function public.baladi_friend_remove(uuid, uuid) from public, anon, authenticated;
revoke all on function public.baladi_friend_message_send(uuid, uuid, text, text) from public, anon, authenticated;
grant execute on function public.baladi_friend_request(uuid, uuid) to service_role;
grant execute on function public.baladi_friend_respond(uuid, uuid, boolean) to service_role;
grant execute on function public.baladi_friend_remove(uuid, uuid) to service_role;
grant execute on function public.baladi_friend_message_send(uuid, uuid, text, text) to service_role;

-- These tables are accessed only through the authenticated Edge Function.
alter table public.baladi_meaning_friends enable row level security;
alter table public.baladi_friend_messages enable row level security;
revoke all on public.baladi_meaning_friends, public.baladi_friend_messages from anon, authenticated;
grant select, insert, update, delete on public.baladi_meaning_friends, public.baladi_friend_messages to service_role;
grant usage, select on sequence public.baladi_friend_messages_id_seq to service_role;
