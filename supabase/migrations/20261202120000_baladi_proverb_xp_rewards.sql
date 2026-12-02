create table if not exists public.baladi_proverb_xp_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  level_number integer not null check (level_number between 1 and 100),
  xp_awarded integer not null default 0 check (xp_awarded between 0 and 350),
  created_at timestamptz not null default now(),
  primary key (user_id, level_number)
);

alter table public.baladi_proverb_xp_claims enable row level security;
revoke all on table public.baladi_proverb_xp_claims from anon, authenticated, public;
grant all on table public.baladi_proverb_xp_claims to service_role;

create or replace function public.baladi_award_proverb_xp(p_user_id uuid, p_level integer)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_profile public.baladi_game_profiles%rowtype;
  v_inserted integer := 0;
  v_reward integer := 0;
begin
  if p_user_id is null or p_level < 1 or p_level > 100 then
    raise exception 'مرحله ضرب‌المثل معتبر نیست.';
  end if;

  insert into public.baladi_game_profiles(user_id)
  values (p_user_id)
  on conflict (user_id) do nothing;

  select * into v_profile
  from public.baladi_game_profiles
  where user_id = p_user_id
  for update;

  v_reward := least(350, greatest(0, 499000 - v_profile.xp_total));

  insert into public.baladi_proverb_xp_claims(user_id, level_number, xp_awarded)
  values (p_user_id, p_level, v_reward)
  on conflict (user_id, level_number) do nothing;

  get diagnostics v_inserted = row_count;

  if v_inserted = 0 then
    return jsonb_build_object(
      'ok', true,
      'already_awarded', true,
      'xp_awarded', 0,
      'profile', to_jsonb(v_profile)
    );
  end if;

  update public.baladi_game_profiles
  set xp_total = xp_total + v_reward,
      experience_level = least(500, greatest(1, floor((xp_total + v_reward)::numeric / 1000)::integer + 1)),
      updated_at = now()
  where user_id = p_user_id
  returning * into v_profile;

  return jsonb_build_object(
    'ok', true,
    'already_awarded', false,
    'xp_awarded', v_reward,
    'profile', to_jsonb(v_profile)
  );
end;
$$;

revoke all on function public.baladi_award_proverb_xp(uuid, integer) from public, anon, authenticated;
grant execute on function public.baladi_award_proverb_xp(uuid, integer) to service_role;
