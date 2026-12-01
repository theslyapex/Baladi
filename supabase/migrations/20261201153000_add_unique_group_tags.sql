alter table public.baladi_groups
  add column if not exists tag text not null
  default ('#' || upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 8)));

create unique index if not exists baladi_groups_tag_uidx
  on public.baladi_groups (tag);

alter table public.baladi_groups
  drop constraint if exists baladi_groups_tag_format_check;

alter table public.baladi_groups
  add constraint baladi_groups_tag_format_check
  check (tag ~ '^#[A-F0-9]{8}$');
