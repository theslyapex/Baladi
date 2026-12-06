-- Expand Baladi notifications to ordinary group chat and player level-ups.
alter table public.baladi_notification_preferences
  add column if not exists group_messages boolean not null default true;

create or replace function public.baladi_notify_group_chat_message()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  v_role text;
  v_group_name text;
  v_preview text;
  v_member uuid;
begin
  select gm.role, g.name
    into v_role, v_group_name
  from public.baladi_group_members gm
  join public.baladi_groups g on g.id = new.group_id
  where gm.group_id = new.group_id and gm.user_id = new.user_id;

  -- Leadership announcements already have their own notification category.
  if coalesce(v_role, 'member') in ('leader', 'deputy') then
    return new;
  end if;

  v_preview := left(regexp_replace(coalesce(new.body, ''), '\s+', ' ', 'g'), 120);
  if v_preview = '' and new.sticker_id is not null then
    v_preview := 'یک استیکر در گروه فرستاده شد.';
  end if;
  if v_preview = '' then
    v_preview := 'پیام جدیدی در گروه ثبت شد.';
  end if;

  for v_member in
    select gm.user_id
    from public.baladi_group_members gm
    where gm.group_id = new.group_id and gm.user_id <> new.user_id
  loop
    insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
    values (
      v_member,
      'baladi_group_chat',
      new.group_id::text,
      'message_' || new.id::text,
      'پیام جدید در گروه · ' || coalesce(v_group_name, 'بلدی'),
      v_preview
    )
    on conflict (user_id, source, source_id, event_key) do nothing;
  end loop;
  return new;
end;
$function$;

drop trigger if exists baladi_group_chat_message_notify on public.baladi_group_messages;
create trigger baladi_group_chat_message_notify
after insert on public.baladi_group_messages
for each row execute function public.baladi_notify_group_chat_message();

create or replace function public.baladi_notify_player_progress()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
begin
  if new.experience_level > old.experience_level then
    perform public.push_account_notification(
      new.user_id,
      'baladi_reward',
      new.user_id::text,
      'level_up_' || new.experience_level::text,
      'ارتقای سطح بازیکن!',
      'تبریک! به سطح ' || new.experience_level::text || ' رسیدی. مسیر پیشرفتت ادامه دارد.'
    );
  end if;

  if new.daily_streak > old.daily_streak and new.daily_streak > 1 then
    perform public.push_account_notification(
      new.user_id,
      'baladi_reward',
      new.user_id::text,
      'streak_' || new.daily_streak::text,
      'زنجیرهٔ بازی روزانه',
      'آفرین! زنجیرهٔ حضور روزانه‌ات به ' || new.daily_streak::text || ' روز رسید.'
    );
  end if;
  return new;
end;
$function$;

drop trigger if exists baladi_player_progress_notify on public.baladi_game_profiles;
create trigger baladi_player_progress_notify
after update of experience_level, daily_streak on public.baladi_game_profiles
for each row execute function public.baladi_notify_player_progress();
