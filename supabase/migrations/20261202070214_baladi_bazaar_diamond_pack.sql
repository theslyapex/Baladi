alter table public.baladi_bazaar_purchases
  add column if not exists diamonds integer not null default 0
  check (diamonds >= 0);

-- Permit every server-defined Bazaar reward, including the 100k coin offer
-- and the 10-diamond pack. Keep each product tied to its exact reward.
alter table public.baladi_bazaar_purchases
  drop constraint if exists baladi_bazaar_purchases_coins_check;
alter table public.baladi_bazaar_purchases
  drop constraint if exists baladi_bazaar_purchases_product_id_check;
alter table public.baladi_bazaar_purchases
  drop constraint if exists baladi_bazaar_purchases_product_reward_check;
alter table public.baladi_bazaar_purchases
  add constraint baladi_bazaar_purchases_product_reward_check
  check (
    (product_id = 'coins_1000' and coins = 1000 and diamonds = 0) or
    (product_id = 'coins_2500' and coins = 2500 and diamonds = 0) or
    (product_id = 'coins_6000' and coins = 6000 and diamonds = 0) or
    (product_id = 'coins_12000' and coins = 12000 and diamonds = 0) or
    (product_id = 'coins_25000' and coins = 25000 and diamonds = 0) or
    (product_id = 'coins_100000' and coins = 100000 and diamonds = 0) or
    (product_id = 'diamonds_10' and coins = 0 and diamonds = 10)
  );

alter table public.baladi_game_events
  add column if not exists diamond_delta integer not null default 0;

alter table public.baladi_game_events
  drop constraint if exists baladi_game_events_event_type_check;
alter table public.baladi_game_events
  add constraint baladi_game_events_event_type_check
  check (event_type = any (array[
    'level_completed','hint_used','word_found','bonus_word_found',
    'daily_streak_reward','hint_clue_used','monthly_leaderboard_reward',
    'group_contribution','group_daily_reward','chapter_diamond_reward',
    'admin_coin_adjustment','bazaar_coin_purchase','coin_purchase_approved',
    'group_ad_purchase','daily_wheel_reward','bazaar_diamond_purchase'
  ]::text[]));

create or replace function public.baladi_credit_bazaar_purchase(p_purchase_id uuid)
returns jsonb language plpgsql security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  purchase_row public.baladi_bazaar_purchases%rowtype;
  new_coins integer;
  new_diamonds integer;
begin
  select * into purchase_row from public.baladi_bazaar_purchases
  where id = p_purchase_id for update;
  if not found then raise exception 'خرید بازار پیدا نشد.'; end if;

  if purchase_row.status = 'credited' then
    select coins, diamonds into new_coins, new_diamonds
    from public.baladi_game_profiles where user_id = purchase_row.user_id;
    return jsonb_build_object('ok', true, 'already_credited', true,
      'coins_added', purchase_row.coins, 'diamonds_added', purchase_row.diamonds,
      'coins', coalesce(new_coins, 0), 'diamonds', coalesce(new_diamonds, 0));
  end if;
  if purchase_row.status not in ('verified', 'consumed') then
    raise exception 'خرید هنوز توسط بازار تأیید نشده است.';
  end if;

  update public.baladi_game_profiles
  set coins = coins + purchase_row.coins,
      diamonds = diamonds + purchase_row.diamonds, updated_at = now()
  where user_id = purchase_row.user_id
  returning coins, diamonds into new_coins, new_diamonds;
  if not found then raise exception 'پروفایل بازی کاربر پیدا نشد.'; end if;

  insert into public.baladi_game_events
    (user_id, event_type, event_key, coin_delta, diamond_delta, metadata)
  values (purchase_row.user_id,
    case when purchase_row.diamonds > 0 then 'bazaar_diamond_purchase' else 'bazaar_coin_purchase' end,
    purchase_row.id::text, purchase_row.coins, purchase_row.diamonds,
    jsonb_build_object('purchase_id', purchase_row.id, 'product_id', purchase_row.product_id,
      'order_id', purchase_row.order_id, 'source', 'cafebazaar'));

  update public.baladi_bazaar_purchases
  set status = 'credited', credited_at = now(), updated_at = now(), last_error = ''
  where id = purchase_row.id;

  return jsonb_build_object('ok', true, 'already_credited', false,
    'coins_added', purchase_row.coins, 'diamonds_added', purchase_row.diamonds,
    'coins', new_coins, 'diamonds', new_diamonds);
end;
$function$;

revoke all on function public.baladi_credit_bazaar_purchase(uuid) from public, anon, authenticated;
grant execute on function public.baladi_credit_bazaar_purchase(uuid) to service_role;
