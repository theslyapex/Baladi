create or replace function public.baladi_spend_proverb_letter_hint(p_user_id uuid, p_level integer, p_letter text)
returns jsonb
language plpgsql
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_profile public.baladi_game_profiles%rowtype;
  v_letter text := normalize(trim(coalesce(p_letter, '')), NFC);
  v_cost constant integer := 195;
begin
  if p_level < 1 or p_level > 100 or char_length(v_letter) < 1 or char_length(v_letter) > 2 then
    raise exception 'اطلاعات راهنمای ضرب‌المثل معتبر نیست.';
  end if;
  select * into v_profile from public.baladi_game_profiles
  where user_id = p_user_id for update;
  if not found then raise exception 'حساب بازی پیدا نشد.'; end if;
  if v_profile.coins < v_cost then
    raise exception 'برای خرید این راهنما حداقل ۱۹۵ سکه لازم داری.';
  end if;
  update public.baladi_game_profiles
  set coins = coins - v_cost, hints_used = hints_used + 1, updated_at = now()
  where user_id = p_user_id returning * into v_profile;
  insert into public.baladi_game_events(user_id, event_type, level_number, coin_delta, metadata)
  values (
    p_user_id, 'hint_clue_used', p_level, -v_cost,
    jsonb_build_object('cost', v_cost, 'letter', v_letter, 'source', 'proverb_game')
  );
  return jsonb_build_object('coins', v_profile.coins, 'cost', v_cost, 'level', p_level);
end;
$function$;
