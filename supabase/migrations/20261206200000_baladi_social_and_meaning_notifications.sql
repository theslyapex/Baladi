alter table public.baladi_notification_preferences
  add column if not exists friend_requests boolean not null default true,
  add column if not exists private_messages boolean not null default true,
  add column if not exists meaning_match_invites boolean not null default true,
  add column if not exists meaning_turns boolean not null default true;

create or replace function public.baladi_notify_friend_relationship()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_name text;
begin
  if tg_op = 'INSERT' or old.status is distinct from new.status then
    if new.status = 'pending' then
      select display_name into v_name from public.baladi_game_profiles where user_id = new.requester_id;
      insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
      values (new.addressee_id, 'baladi_friend', new.id::text, 'request_received',
        'درخواست دوستی جدید', coalesce(v_name, 'یک بازیکن') || ' برایت درخواست دوستی فرستاده است.')
      on conflict (user_id, source, source_id, event_key) do nothing;
    elsif new.status = 'accepted' then
      select display_name into v_name from public.baladi_game_profiles where user_id = new.addressee_id;
      insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
      values (new.requester_id, 'baladi_friend', new.id::text, 'request_accepted',
        'درخواست دوستی پذیرفته شد', coalesce(v_name, 'بازیکن') || ' درخواست دوستی‌ات را پذیرفت. حالا می‌توانید گفتگو کنید.')
      on conflict (user_id, source, source_id, event_key) do nothing;
    end if;
  end if;
  return new;
end; $$;

drop trigger if exists baladi_friend_relationship_notify on public.baladi_meaning_friends;
create trigger baladi_friend_relationship_notify after insert or update of status
on public.baladi_meaning_friends for each row execute function public.baladi_notify_friend_relationship();

create or replace function public.baladi_notify_friend_message()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_recipient uuid; v_sender text; v_body text;
begin
  select case when f.requester_id = new.sender_id then f.addressee_id else f.requester_id end
    into v_recipient from public.baladi_meaning_friends f
    where f.id = new.friendship_id and f.status = 'accepted';
  if v_recipient is null then return new; end if;
  select display_name into v_sender from public.baladi_game_profiles where user_id = new.sender_id;
  v_body := case when new.sticker_id is not null then 'یک استیکر برایت فرستاد.'
    else left(coalesce(new.body, 'پیام جدید'), 120) end;
  insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
  values (v_recipient, 'baladi_friend_chat', new.id::text, 'message_received',
    'پیام جدید از ' || coalesce(v_sender, 'دوستت'), v_body)
  on conflict (user_id, source, source_id, event_key) do nothing;
  return new;
end; $$;

drop trigger if exists baladi_friend_message_notify on public.baladi_friend_messages;
create trigger baladi_friend_message_notify after insert on public.baladi_friend_messages
for each row execute function public.baladi_notify_friend_message();

create or replace function public.baladi_notify_meaning_invite()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_sender text;
begin
  if new.status <> 'pending' then return new; end if;
  select display_name into v_sender from public.baladi_game_profiles where user_id = new.player_one;
  insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
  values (new.player_two, 'baladi_meaning', new.id::text, 'invite_received',
    'چالش جدید معنی کلمات', coalesce(v_sender, 'یک بازیکن') || ' تو را به مسابقهٔ معنی کلمات دعوت کرده است.')
  on conflict (user_id, source, source_id, event_key) do nothing;
  return new;
end; $$;

drop trigger if exists baladi_meaning_invite_notify on public.baladi_meaning_matches;
create trigger baladi_meaning_invite_notify after insert on public.baladi_meaning_matches
for each row when (new.status = 'pending') execute function public.baladi_notify_meaning_invite();

create or replace function public.baladi_notify_meaning_match_updates()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_opponent_name text; v_player uuid; v_is_winner boolean; v_is_draw boolean;
begin
  if new.status = 'active' and new.active_player_id is not null
     and (old.status is distinct from new.status or old.active_player_id is distinct from new.active_player_id) then
    select display_name into v_opponent_name from public.baladi_game_profiles
    where user_id = case when new.active_player_id = new.player_one then new.player_two else new.player_one end;
    insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
    values (new.active_player_id, 'baladi_meaning', new.id::text,
      'turn_' || new.current_round::text || '_' || new.active_player_id::text,
      'نوبت تو در معنی کلمات است',
      'اکنون نوبت تو در مسابقه با ' || coalesce(v_opponent_name, 'حریفت') || ' رسیده است.')
    on conflict (user_id, source, source_id, event_key) do nothing;
  end if;
  if old.status is distinct from new.status and new.status in ('completed', 'forfeit') then
    v_is_draw := new.player_one_score = new.player_two_score and coalesce(array_length(new.winner_ids, 1), 0) = 0;
    foreach v_player in array array[new.player_one, new.player_two] loop
      v_is_winner := new.winner_ids @> array[v_player]::uuid[]
        or (coalesce(array_length(new.winner_ids, 1), 0) = 0 and
          ((new.player_one_score > new.player_two_score and v_player = new.player_one) or
           (new.player_two_score > new.player_one_score and v_player = new.player_two)));
      insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
      values (v_player, 'baladi_meaning', new.id::text, 'result_' || v_player::text,
        case when v_is_draw then 'مسابقهٔ معنی کلمات به پایان رسید'
             when v_is_winner then 'پیروزی در نبرد واژه‌ها!' else 'نتیجهٔ نبرد واژه‌ها' end,
        case when v_is_draw then 'مسابقه با نتیجهٔ مساوی به پایان رسید.'
             when v_is_winner then 'تبریک! در مسابقهٔ معنی کلمات پیروز شدی.'
             else 'مسابقهٔ معنی کلمات به پایان رسید. نتیجه را در تاریخچه ببین.' end)
      on conflict (user_id, source, source_id, event_key) do nothing;
    end loop;
  end if;
  return new;
end; $$;

drop trigger if exists baladi_meaning_match_update_notify on public.baladi_meaning_matches;
create trigger baladi_meaning_match_update_notify after update of status, active_player_id, current_round
on public.baladi_meaning_matches for each row execute function public.baladi_notify_meaning_match_updates();

create index if not exists account_notifications_baladi_inbox_idx
on public.account_notifications(user_id, created_at desc) where source like 'baladi_%';
