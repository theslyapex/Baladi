drop trigger if exists baladi_meaning_invite_notify on public.baladi_meaning_matches;
create trigger baladi_meaning_invite_notify
after insert or update of status on public.baladi_meaning_matches
for each row when (new.status = 'pending')
execute function public.baladi_notify_meaning_invite();

create or replace function public.baladi_notify_duel_invite_response()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_recipient_name text;
begin
  if old.status is distinct from new.status and new.status = 'accepted' then
    select display_name into v_recipient_name from public.baladi_game_profiles where user_id = new.recipient_id;
    insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
    values (new.sender_id, 'baladi_duel', new.id::text, 'invite_accepted',
      'دعوت مسابقه پذیرفته شد', coalesce(v_recipient_name, 'بازیکن') || ' دعوت مسابقهٔ دونفره‌ات را پذیرفت.')
    on conflict (user_id, source, source_id, event_key) do nothing;
  end if;
  return new;
end; $$;

drop trigger if exists baladi_duel_invite_response_notify on public.baladi_duel_invites;
create trigger baladi_duel_invite_response_notify after update of status on public.baladi_duel_invites
for each row execute function public.baladi_notify_duel_invite_response();

create or replace function public.baladi_notify_meaning_match_updates()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_opponent_name text; v_player uuid; v_is_winner boolean; v_is_draw boolean; v_winner_id uuid;
begin
  if old.status is distinct from new.status and old.status = 'pending' and new.status = 'active' then
    select display_name into v_opponent_name from public.baladi_game_profiles where user_id = new.player_two;
    insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
    values (new.player_one, 'baladi_meaning', new.id::text, 'invite_accepted',
      'دعوت معنی کلمات پذیرفته شد', coalesce(v_opponent_name, 'حریفت') || ' دعوت مسابقهٔ معنی کلمات را پذیرفت.')
    on conflict (user_id, source, source_id, event_key) do nothing;
  end if;
  if new.status = 'active' and new.active_player_id is not null
     and (old.status is distinct from new.status or old.active_player_id is distinct from new.active_player_id or old.current_round is distinct from new.current_round) then
    select display_name into v_opponent_name from public.baladi_game_profiles
    where user_id = case when new.active_player_id = new.player_one then new.player_two else new.player_one end;
    insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
    values (new.active_player_id, 'baladi_meaning', new.id::text,
      'turn_' || new.current_round::text || '_' || new.active_player_id::text,
      'نوبت تو در معنی کلمات است', 'اکنون نوبت تو در مسابقه با ' || coalesce(v_opponent_name, 'حریفت') || ' رسیده است.')
    on conflict (user_id, source, source_id, event_key) do nothing;
  end if;
  if old.status is distinct from new.status and new.status in ('completed', 'forfeit') then
    v_is_draw := new.player_one_score = new.player_two_score and coalesce(array_length(new.winner_ids, 1), 0) = 0;
    if not v_is_draw and coalesce(array_length(new.winner_ids, 1), 0) = 0 then
      v_winner_id := case when new.player_one_score > new.player_two_score then new.player_one
                          when new.player_two_score > new.player_one_score then new.player_two else null end;
    end if;
    foreach v_player in array array[new.player_one, new.player_two] loop
      v_is_winner := new.winner_ids @> array[v_player]::uuid[] or v_player = v_winner_id;
      insert into public.account_notifications(user_id, source, source_id, event_key, title, body)
      values (v_player, 'baladi_meaning', new.id::text, 'result_' || v_player::text,
        case when v_is_draw then 'مسابقهٔ معنی کلمات به پایان رسید' when v_is_winner then 'پیروزی در نبرد واژه‌ها!' else 'نتیجهٔ نبرد واژه‌ها' end,
        case when v_is_draw then 'مسابقه با نتیجهٔ مساوی به پایان رسید.' when v_is_winner then 'تبریک! در مسابقهٔ معنی کلمات پیروز شدی.' else 'مسابقهٔ معنی کلمات به پایان رسید. نتیجه را در تاریخچه ببین.' end)
      on conflict (user_id, source, source_id, event_key) do nothing;
    end loop;
  end if;
  return new;
end; $$;
