alter table public.baladi_meaning_questions add column if not exists source text not null default 'بانک داخلی';
alter table public.baladi_meaning_questions add column if not exists source_license text not null default 'داخلی';
alter table public.baladi_meaning_questions add column if not exists source_url text not null default '';
create index if not exists baladi_meaning_questions_active_word_idx on public.baladi_meaning_questions (is_active, word);
