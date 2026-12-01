alter table public.baladi_group_ads
  add column if not exists ad_title varchar(32) not null default '',
  add column if not exists ad_description varchar(220) not null default '',
  add column if not exists ad_color text not null default '#1F8A70';

alter table public.baladi_group_ads
  drop constraint if exists baladi_group_ads_ad_color_check;
alter table public.baladi_group_ads
  add constraint baladi_group_ads_ad_color_check
  check (ad_color = any (array[
    '#1F8A70','#2673C9','#7956B8','#B83D52','#B7791F','#455A64','#C04E78'
  ]));

drop function if exists public.baladi_purchase_group_ad(uuid, uuid, integer);

create function public.baladi_purchase_group_ad(
  p_user_id uuid,
  p_group_id uuid,
  p_duration_hours integer,
  p_ad_title text,
  p_ad_description text,
  p_ad_color text
)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_role text;
  v_price integer;
  v_profile public.baladi_game_profiles%rowtype;
  v_current_end timestamptz;
  v_start timestamptz;
  v_end timestamptz;
  v_ad public.baladi_group_ads%rowtype;
  v_title text := btrim(coalesce(p_ad_title, ''));
  v_description text := btrim(coalesce(p_ad_description, ''));
  v_color text := coalesce(p_ad_color, '');
begin
  v_price := case p_duration_hours
    when 12 then 10000 when 24 then 19000 when 36 then 28000
    when 48 then 36000 when 60 then 42000 when 72 then 47000
    when 100 then 50000 when 200 then 105000 when 300 then 200000
    when 400 then 295000 else null end;
  if v_price is null then raise exception 'مدت تبلیغ انتخاب‌شده معتبر نیست.'; end if;
  if char_length(v_title) < 1 or char_length(v_title) > 32 then
    raise exception 'نام نمایشی تبلیغ باید بین ۱ تا ۳۲ نویسه باشد.';
  end if;
  if char_length(v_description) > 220 then
    raise exception 'توضیحات تبلیغ نباید بیشتر از ۲۲۰ نویسه باشد.';
  end if;
  if v_color <> all (array[
    '#1F8A70','#2673C9','#7956B8','#B83D52','#B7791F','#455A64','#C04E78'
  ]) then
    raise exception 'رنگ انتخاب‌شده برای تبلیغ معتبر نیست.';
  end if;
  perform 1 from public.baladi_groups where id = p_group_id for update;
  if not found then raise exception 'گروه پیدا نشد.'; end if;
  select role into v_role from public.baladi_group_members
    where group_id = p_group_id and user_id = p_user_id for update;
  if v_role is null or v_role not in ('leader', 'deputy') then
    raise exception 'فقط رهبر یا قائم‌مقام گروه می‌تواند تبلیغ ثبت کند.';
  end if;
  select * into v_profile from public.baladi_game_profiles where user_id = p_user_id for update;
  if not found or v_profile.coins < v_price then
    raise exception 'موجودی سکه برای خرید این تبلیغ کافی نیست.';
  end if;
  select max(ends_at) into v_current_end from public.baladi_group_ads
    where group_id = p_group_id and ends_at > now();
  v_start := greatest(now(), coalesce(v_current_end, now()));
  v_end := v_start + make_interval(hours => p_duration_hours);
  update public.baladi_game_profiles set coins = coins - v_price, updated_at = now()
    where user_id = p_user_id returning * into v_profile;
  insert into public.baladi_group_ads(
    group_id,purchased_by,duration_hours,coins_spent,starts_at,ends_at,
    ad_title,ad_description,ad_color
  )
    values(
      p_group_id,p_user_id,p_duration_hours,v_price,v_start,v_end,
      v_title,v_description,v_color
    ) returning * into v_ad;
  insert into public.baladi_game_events(user_id,event_type,event_key,coin_delta,metadata,created_at)
    values(p_user_id,'group_ad_purchase',v_ad.id::text,-v_price,
      jsonb_build_object('group_id',p_group_id,'ad_id',v_ad.id,'duration_hours',p_duration_hours,
      'coins_spent',v_price,'starts_at',v_start,'ends_at',v_end,
      'ad_title',v_title,'ad_color',v_color),now());
  return jsonb_build_object('ok',true,'ad',to_jsonb(v_ad),
    'profile',jsonb_build_object('coins',v_profile.coins),'coins_spent',v_price);
end;
$function$;

revoke all on function public.baladi_purchase_group_ad(uuid,uuid,integer,text,text,text) from public, anon, authenticated;
grant execute on function public.baladi_purchase_group_ad(uuid,uuid,integer,text,text,text) to service_role;
