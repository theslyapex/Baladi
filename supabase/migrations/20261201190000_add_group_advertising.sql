create table if not exists public.baladi_group_ads (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.baladi_groups(id) on delete cascade,
  purchased_by uuid not null references auth.users(id) on delete cascade,
  duration_hours integer not null check (duration_hours in (12,24,36,48,60,72,100,200,300,400)),
  coins_spent integer not null check (coins_spent > 0),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint baladi_group_ads_time_check check (ends_at > starts_at)
);
create index if not exists baladi_group_ads_active_idx on public.baladi_group_ads (ends_at desc, group_id);
alter table public.baladi_group_ads enable row level security;
revoke all on public.baladi_group_ads from public, anon, authenticated;
grant select, insert, update, delete on public.baladi_group_ads to service_role;

create or replace function public.baladi_purchase_group_ad(p_user_id uuid, p_group_id uuid, p_duration_hours integer)
returns jsonb language plpgsql security definer set search_path to 'public', 'pg_temp'
as $function$
declare
  v_role text;
  v_price integer;
  v_profile public.baladi_game_profiles%rowtype;
  v_current_end timestamptz;
  v_start timestamptz;
  v_end timestamptz;
  v_ad public.baladi_group_ads%rowtype;
begin
  v_price := case p_duration_hours
    when 12 then 10000 when 24 then 19000 when 36 then 28000
    when 48 then 36000 when 60 then 42000 when 72 then 47000
    when 100 then 50000 when 200 then 105000 when 300 then 200000
    when 400 then 295000 else null end;
  if v_price is null then raise exception 'مدت تبلیغ انتخاب‌شده معتبر نیست.'; end if;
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
  insert into public.baladi_group_ads(group_id,purchased_by,duration_hours,coins_spent,starts_at,ends_at)
    values(p_group_id,p_user_id,p_duration_hours,v_price,v_start,v_end) returning * into v_ad;
  insert into public.baladi_game_events(user_id,event_type,event_key,coin_delta,metadata,created_at)
    values(p_user_id,'group_ad_purchase',v_ad.id::text,-v_price,
      jsonb_build_object('group_id',p_group_id,'ad_id',v_ad.id,'duration_hours',p_duration_hours,
      'coins_spent',v_price,'starts_at',v_start,'ends_at',v_end),now());
  return jsonb_build_object('ok',true,'ad',to_jsonb(v_ad),
    'profile',jsonb_build_object('coins',v_profile.coins),'coins_spent',v_price);
end;
$function$;
revoke all on function public.baladi_purchase_group_ad(uuid,uuid,integer) from public, anon, authenticated;
grant execute on function public.baladi_purchase_group_ad(uuid,uuid,integer) to service_role;

alter table public.baladi_game_events drop constraint if exists baladi_game_events_event_type_check;
alter table public.baladi_game_events add constraint baladi_game_events_event_type_check
check (event_type = any (array[
  'level_completed','hint_used','word_found','bonus_word_found','daily_streak_reward',
  'hint_clue_used','monthly_leaderboard_reward','group_contribution','group_daily_reward',
  'chapter_diamond_reward','admin_coin_adjustment','bazaar_coin_purchase',
  'coin_purchase_approved','group_ad_purchase'
]));
