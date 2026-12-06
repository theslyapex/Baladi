create table if not exists public.baladi_word_treasure_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  word_threshold integer not null check (word_threshold in (100, 150, 200, 300, 500)),
  reward_type text not null check (reward_type in ('coins', 'diamonds')),
  reward_amount integer not null check (reward_amount > 0),
  claimed_at timestamptz not null default now(),
  primary key (user_id, word_threshold)
);

alter table public.baladi_word_treasure_claims enable row level security;
revoke all on table public.baladi_word_treasure_claims from anon, authenticated, public;
grant all on table public.baladi_word_treasure_claims to service_role;

create or replace function public.baladi_claim_word_treasure_reward(p_user_id uuid, p_threshold integer)
returns jsonb language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_profile public.baladi_game_profiles%rowtype;
  v_word_count integer;
  v_reward_type text;
  v_reward_amount integer;
  v_inserted integer := 0;
begin
  if p_user_id is null then raise exception 'حساب کاربری معتبر نیست.'; end if;
  select reward_type, reward_amount into v_reward_type, v_reward_amount
  from (values (100, 'diamonds', 1), (150, 'coins', 1000), (200, 'diamonds', 1), (300, 'diamonds', 2), (500, 'coins', 4000))
    as rewards(threshold, reward_type, reward_amount)
  where threshold = p_threshold;
  if v_reward_type is null then raise exception 'جایزهٔ این تعداد کلمه معتبر نیست.'; end if;
  insert into public.baladi_game_profiles(user_id) values (p_user_id) on conflict (user_id) do nothing;
  select * into v_profile from public.baladi_game_profiles where user_id = p_user_id for update;
  select count(distinct lower(btrim(metadata->>'word')))::integer into v_word_count
  from public.baladi_game_events
  where user_id = p_user_id and event_type in ('word_found', 'bonus_word_found')
    and coalesce(btrim(metadata->>'word'), '') <> '';
  if v_word_count < p_threshold then raise exception 'هنوز به تعداد لازم کلمه نرسیده‌ای.'; end if;
  insert into public.baladi_word_treasure_claims(user_id, word_threshold, reward_type, reward_amount)
  values (p_user_id, p_threshold, v_reward_type, v_reward_amount) on conflict (user_id, word_threshold) do nothing;
  get diagnostics v_inserted = row_count;
  if v_inserted = 0 then
    return jsonb_build_object('ok', true, 'already_claimed', true, 'word_count', v_word_count,
      'reward_type', v_reward_type, 'reward_amount', v_reward_amount, 'profile', to_jsonb(v_profile));
  end if;
  update public.baladi_game_profiles
  set coins = coins + case when v_reward_type = 'coins' then v_reward_amount else 0 end,
      diamonds = diamonds + case when v_reward_type = 'diamonds' then v_reward_amount else 0 end,
      updated_at = now()
  where user_id = p_user_id returning * into v_profile;
  return jsonb_build_object('ok', true, 'already_claimed', false, 'word_count', v_word_count,
    'reward_type', v_reward_type, 'reward_amount', v_reward_amount, 'profile', to_jsonb(v_profile));
end;
$$;
revoke all on function public.baladi_claim_word_treasure_reward(uuid, integer) from public, anon, authenticated;
grant execute on function public.baladi_claim_word_treasure_reward(uuid, integer) to service_role;
