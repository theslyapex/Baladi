CREATE OR REPLACE FUNCTION public.baladi_credit_bazaar_purchase(p_purchase_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  purchase_row public.baladi_bazaar_purchases%rowtype;
  new_balance integer;
begin
  select * into purchase_row
  from public.baladi_bazaar_purchases
  where id = p_purchase_id
  for update;

  if not found then
    raise exception 'خرید بازار پیدا نشد.';
  end if;

  if purchase_row.status = 'credited' then
    select coins into new_balance
    from public.baladi_game_profiles
    where user_id = purchase_row.user_id;
    return jsonb_build_object(
      'ok', true,
      'already_credited', true,
      'coins_added', purchase_row.coins,
      'coins', coalesce(new_balance, 0)
    );
  end if;

  -- Only a purchase already validated by the Bazaar API may be credited.
  -- "consumed" is retained for compatibility with older verified records.
  if purchase_row.status not in ('verified', 'consumed') then
    raise exception 'خرید هنوز توسط بازار تأیید نشده است.';
  end if;

  update public.baladi_game_profiles
  set coins = coins + purchase_row.coins,
      updated_at = now()
  where user_id = purchase_row.user_id
  returning coins into new_balance;

  if not found then
    raise exception 'پروفایل بازی کاربر پیدا نشد.';
  end if;

  insert into public.baladi_game_events (
    user_id, event_type, event_key, coin_delta, metadata
  ) values (
    purchase_row.user_id,
    'bazaar_coin_purchase',
    purchase_row.id::text,
    purchase_row.coins,
    jsonb_build_object(
      'purchase_id', purchase_row.id,
      'product_id', purchase_row.product_id,
      'order_id', purchase_row.order_id,
      'source', 'cafebazaar'
    )
  );

  update public.baladi_bazaar_purchases
  set status = 'credited',
      credited_at = now(),
      updated_at = now(),
      last_error = ''
  where id = purchase_row.id;

  return jsonb_build_object(
    'ok', true,
    'already_credited', false,
    'coins_added', purchase_row.coins,
    'coins', new_balance
  );
end;
$function$;

REVOKE ALL ON FUNCTION public.baladi_credit_bazaar_purchase(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.baladi_credit_bazaar_purchase(uuid) TO service_role;
