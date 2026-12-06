do $$
begin
  if not exists (select 1 from vault.decrypted_secrets where name = 'baladi_push_dispatch_token') then
    perform vault.create_secret(gen_random_uuid()::text || gen_random_uuid()::text, 'baladi_push_dispatch_token');
  end if;
end;
$$;

create or replace function public.baladi_validate_push_dispatch_token(p_token text)
returns boolean language plpgsql security definer
set search_path = 'public', 'pg_temp' as $$
declare v_secret text;
begin
  select decrypted_secret into v_secret from vault.decrypted_secrets
  where name = 'baladi_push_dispatch_token' limit 1;
  return p_token is not null and v_secret is not null and p_token = v_secret;
end; $$;

revoke all on function public.baladi_validate_push_dispatch_token(text) from public, anon, authenticated;
grant execute on function public.baladi_validate_push_dispatch_token(text) to service_role;

select cron.schedule('baladi-push-dispatch', '* * * * *', $job$
  select net.http_post(
    url := 'https://srfldjfrzmtnlabusssq.supabase.co/functions/v1/baladi-push-dispatch',
    headers := jsonb_build_object('Content-Type','application/json',
      'x-baladi-push-token',(select decrypted_secret from vault.decrypted_secrets where name='baladi_push_dispatch_token' limit 1)),
    body := '{}'::jsonb,
    timeout_milliseconds := 10000
  );
$job$);
