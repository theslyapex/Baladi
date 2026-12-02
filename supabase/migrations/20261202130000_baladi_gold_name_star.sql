alter table public.baladi_game_profiles
  add column if not exists has_gold_star boolean not null default false;

alter table public.baladi_cosmetic_catalog
  add column if not exists price_diamonds integer not null default 0
  check (price_diamonds >= 0);

alter table public.baladi_cosmetic_catalog
  drop constraint if exists baladi_cosmetic_catalog_kind_check;
alter table public.baladi_cosmetic_catalog
  add constraint baladi_cosmetic_catalog_kind_check
  check (kind = any (array['avatar_unlock','avatar','frame','sticker','gold_star']::text[]));

insert into public.baladi_cosmetic_catalog (id, kind, display_name, price_coins, price_diamonds, asset_path, is_active, sort_order)
values ('gold_name_star', 'gold_star', 'ستاره طلایی نام', 0, 50, 'icons8://gold-star', true, 7)
on conflict (id) do update set
  kind = excluded.kind, display_name = excluded.display_name, price_coins = 0,
  price_diamonds = 50, asset_path = excluded.asset_path, is_active = true, sort_order = 7;

create or replace function public.baladi_purchase_gold_star(p_user_id uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp
as $$
declare v_profile public.baladi_game_profiles%rowtype;
begin
  if p_user_id is null then raise exception 'حساب بازیکن معتبر نیست.'; end if;
  select * into v_profile from public.baladi_game_profiles where user_id = p_user_id for update;
  if not found then raise exception 'پروفایل بازی پیدا نشد.'; end if;
  if v_profile.has_gold_star then raise exception 'ستاره طلایی را قبلاً خریداری کرده‌ای.'; end if;
  if v_profile.diamonds < 50 then raise exception 'برای خرید ستاره طلایی به ۵۰ الماس نیاز داری.'; end if;
  update public.baladi_game_profiles
    set diamonds = diamonds - 50, has_gold_star = true, updated_at = now()
    where user_id = p_user_id returning * into v_profile;
  insert into public.baladi_user_cosmetics(user_id, cosmetic_id)
    values (p_user_id, 'gold_name_star') on conflict (user_id, cosmetic_id) do nothing;
  return jsonb_build_object('profile', to_jsonb(v_profile),
    'item', jsonb_build_object('id','gold_name_star','kind','gold_star','display_name','ستاره طلایی نام','price_diamonds',50));
end;
$$;
revoke all on function public.baladi_purchase_gold_star(uuid) from public, anon, authenticated;
grant execute on function public.baladi_purchase_gold_star(uuid) to service_role;
