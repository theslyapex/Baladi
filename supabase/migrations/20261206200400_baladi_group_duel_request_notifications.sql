alter table public.baladi_notification_preferences
  add column if not exists group_duel_requests boolean not null default true;

create or replace function public.baladi_notify_group_duel_request()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_sender text; v_member uuid;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    select display_name into v_sender from public.baladi_game_profiles where user_id = new.requester_id;
    for v_member in select gm.user_id from public.baladi_group_members gm
      where gm.group_id = new.group_id and gm.user_id <> new.requester_id
    loop
      insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
      values (v_member, 'baladi_group_duel', new.id::text, 'request_received',
        'درخواست بازی در گروه', coalesce(v_sender, 'یکی از اعضای گروه') || ' درخواست مسابقهٔ دونفره فرستاده است.')
      on conflict (user_id, source, source_id, event_key) do nothing;
    end loop;
  elsif tg_op = 'UPDATE' and old.status is distinct from new.status and new.status = 'accepted' then
    select display_name into v_sender from public.baladi_game_profiles where user_id = new.accepted_by;
    insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
    values (new.requester_id, 'baladi_group_duel', new.id::text, 'request_accepted',
      'درخواست بازی گروهی پذیرفته شد', coalesce(v_sender, 'یکی از اعضای گروه') || ' درخواست بازی تو را پذیرفت.')
    on conflict (user_id, source, source_id, event_key) do nothing;
  end if;
  return new;
end; $$;

drop trigger if exists baladi_group_duel_request_notify on public.baladi_group_duel_requests;
create trigger baladi_group_duel_request_notify after insert or update of status
on public.baladi_group_duel_requests for each row execute function public.baladi_notify_group_duel_request();
