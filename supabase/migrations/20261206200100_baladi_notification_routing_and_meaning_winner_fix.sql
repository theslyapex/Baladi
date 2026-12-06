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
  values (v_recipient, 'baladi_friend_chat', new.friendship_id::text, 'message_' || new.id::text,
    'پیام جدید از ' || coalesce(v_sender, 'دوستت'), v_body)
  on conflict (user_id, source, source_id, event_key) do nothing;
  return new;
end; $$;

create or replace function public.baladi_notify_meaning_match_updates()
returns trigger language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_opponent_name text; v_player uuid; v_is_winner boolean; v_is_draw boolean; v_winner_id uuid;
begin
  if new.status = 'active' and new.active_player_id is not null
     and (old.status is distinct from new.status or old.active_player_id is distinct from new.active_player_id or old.current_round is distinct from new.current_round) then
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
    if not v_is_draw and coalesce(array_length(new.winner_ids, 1), 0) = 0 then
      v_winner_id := case when new.player_one_score > new.player_two_score then new.player_one
                          when new.player_two_score > new.player_one_score then new.player_two else null end;
    end if;
    foreach v_player in array array[new.player_one, new.player_two] loop
      v_is_winner := new.winner_ids @> array[v_player]::uuid[] or v_player = v_winner_id;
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
