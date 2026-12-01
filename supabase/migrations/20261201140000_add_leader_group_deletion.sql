create or replace function public.baladi_delete_group(
  p_user_id uuid,
  p_group_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_role text;
begin
  select role into v_role
  from public.baladi_group_members
  where group_id = p_group_id and user_id = p_user_id
  for update;

  if v_role is distinct from 'leader' then
    raise exception 'فقط رهبر گروه می‌تواند گروه را حذف کند.';
  end if;

  delete from public.baladi_groups
  where id = p_group_id;

  if not found then
    raise exception 'گروه پیدا نشد.';
  end if;

  return jsonb_build_object('ok', true, 'deleted_group_id', p_group_id);
end;
$function$;

revoke all on function public.baladi_delete_group(uuid, uuid) from public, anon, authenticated;
grant execute on function public.baladi_delete_group(uuid, uuid) to service_role;
