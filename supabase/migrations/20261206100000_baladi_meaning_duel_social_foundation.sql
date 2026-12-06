create table if not exists public.baladi_meaning_questions (
 id bigint generated always as identity primary key, word text not null unique, meaning text not null,
 options jsonb not null check(jsonb_typeof(options)='array' and jsonb_array_length(options)=4),
 correct_option smallint not null check(correct_option between 0 and 3),
 difficulty smallint not null default 1 check(difficulty between 1 and 3), is_active boolean not null default true,
 created_at timestamptz not null default now()
);
create table if not exists public.baladi_meaning_matches (
 id uuid primary key default gen_random_uuid(), player_one uuid not null references auth.users(id) on delete cascade,
 player_two uuid not null references auth.users(id) on delete cascade,
 status text not null default 'active' check(status in ('active','completed','forfeit','cancelled')),
 current_round smallint not null default 1 check(current_round between 1 and 10),
 active_player_id uuid references auth.users(id), turn_started_at timestamptz, turn_deadline_at timestamptz,
 player_one_score smallint not null default 0 check(player_one_score between 0 and 50),
 player_two_score smallint not null default 0 check(player_two_score between 0 and 50),
 player_one_missed_turns smallint not null default 0, player_two_missed_turns smallint not null default 0,
 winner_ids uuid[] not null default '{}', created_at timestamptz not null default now(), completed_at timestamptz,
 check(player_one<>player_two)
);
create table if not exists public.baladi_meaning_rounds (
 match_id uuid not null references public.baladi_meaning_matches(id) on delete cascade,
 round_no smallint not null check(round_no between 1 and 10), question_ids bigint[] not null,
 first_player_id uuid not null references auth.users(id), primary key(match_id,round_no)
);
create table if not exists public.baladi_meaning_turns (
 match_id uuid not null, round_no smallint not null, user_id uuid not null references auth.users(id) on delete cascade,
 status text not null default 'waiting' check(status in ('waiting','active','completed','timed_out','forfeit')),
 score smallint not null default 0 check(score between 0 and 5), answers jsonb not null default '[]'::jsonb,
 entered_at timestamptz, deadline_at timestamptz, missed_turns smallint not null default 0, completed_at timestamptz,
 primary key(match_id,round_no,user_id),
 foreign key(match_id,round_no) references public.baladi_meaning_rounds(match_id,round_no) on delete cascade
);
create table if not exists public.baladi_meaning_friends (
 id uuid primary key default gen_random_uuid(), requester_id uuid not null references auth.users(id) on delete cascade,
 addressee_id uuid not null references auth.users(id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','accepted','declined','blocked')),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 check(requester_id<>addressee_id), unique(requester_id,addressee_id)
);
create table if not exists public.baladi_friend_messages (
 id bigint generated always as identity primary key, friendship_id uuid not null references public.baladi_meaning_friends(id) on delete cascade,
 sender_id uuid not null references auth.users(id) on delete cascade, body text,
 sticker_id text references public.baladi_cosmetic_catalog(id), created_at timestamptz not null default now(), deleted_at timestamptz,
 check(nullif(trim(body),'') is not null or sticker_id is not null)
);
create table if not exists public.baladi_meaning_messages (
 id bigint generated always as identity primary key, match_id uuid not null references public.baladi_meaning_matches(id) on delete cascade,
 sender_id uuid not null references auth.users(id) on delete cascade, body text,
 sticker_id text references public.baladi_cosmetic_catalog(id), created_at timestamptz not null default now(), deleted_at timestamptz,
 check(nullif(trim(body),'') is not null or sticker_id is not null)
);
create table if not exists public.baladi_meaning_capacity_boosts (
 user_id uuid primary key references auth.users(id) on delete cascade, expires_at timestamptz not null, created_at timestamptz not null default now()
);
create table if not exists public.baladi_meaning_online_presence (
 user_id uuid primary key references auth.users(id) on delete cascade, last_seen_at timestamptz not null default now()
);
create index if not exists baladi_meaning_matches_p1_status on public.baladi_meaning_matches(player_one,status);
create index if not exists baladi_meaning_matches_p2_status on public.baladi_meaning_matches(player_two,status);
create index if not exists baladi_meaning_friends_addressee_status on public.baladi_meaning_friends(addressee_id,status);
create index if not exists baladi_friend_messages_thread on public.baladi_friend_messages(friendship_id,created_at);
create index if not exists baladi_meaning_messages_thread on public.baladi_meaning_messages(match_id,created_at);
create index if not exists baladi_meaning_presence_seen on public.baladi_meaning_online_presence(last_seen_at desc);
alter table public.baladi_meaning_questions enable row level security;
alter table public.baladi_meaning_matches enable row level security;
alter table public.baladi_meaning_rounds enable row level security;
alter table public.baladi_meaning_turns enable row level security;
alter table public.baladi_meaning_friends enable row level security;
alter table public.baladi_friend_messages enable row level security;
alter table public.baladi_meaning_messages enable row level security;
alter table public.baladi_meaning_capacity_boosts enable row level security;
alter table public.baladi_meaning_online_presence enable row level security;
revoke all on public.baladi_meaning_questions,public.baladi_meaning_matches,public.baladi_meaning_rounds,public.baladi_meaning_turns,public.baladi_meaning_friends,public.baladi_friend_messages,public.baladi_meaning_messages,public.baladi_meaning_capacity_boosts,public.baladi_meaning_online_presence from anon,authenticated;
grant select,insert,update,delete on public.baladi_meaning_questions,public.baladi_meaning_matches,public.baladi_meaning_rounds,public.baladi_meaning_turns,public.baladi_meaning_friends,public.baladi_friend_messages,public.baladi_meaning_messages,public.baladi_meaning_capacity_boosts,public.baladi_meaning_online_presence to service_role;
grant usage,select on all sequences in schema public to service_role;
insert into public.baladi_meaning_questions(word,meaning,options,correct_option,difficulty) values
('ژرف','دارای عمق زیاد، عمیق','["عمیق","کم‌ارتفاع","ناهموار","شفاف"]',0,1),
('مغموم','اندوهگین و غم‌زده','["خشمگین","اندوهگین","شادمان","شتاب‌زده"]',1,2),
('مبهم','نامشخص و روشن‌نبودن معنا','["آشکار","نامرتب","نامشخص","دلپذیر"]',2,1),
('متین','باوقار و سنجیده','["شتابان","باوقار","شوخ‌طبع","بی‌قرار"]',1,1),
('مآل','سرانجام و عاقبت کار','["آغاز","سرانجام","میانه","علت"]',1,2),
('مقتصد','صرفه‌جو و میانه‌رو در خرج','["ولخرج","صرفه‌جو","بخشنده","بی‌اعتنا"]',1,2),
('فروتن','دارای تواضع و دور از خودبزرگ‌بینی','["مغرور","فروتن","جسور","سخت‌گیر"]',1,1),
('ستبر','ضخیم و تنومند','["باریک","ضخیم","لغزنده","سبک"]',1,2),
('مکدر','تیره و گرفته، یا ناراحت','["شاداب","تیره و گرفته","روشن","آرام"]',1,2),
('مستغنی','بی‌نیاز و مستقل از دیگری','["نیازمند","بی‌نیاز","وابسته","فقیر"]',1,3),
('مبتهج','شادمان و خوشحال','["اندوهگین","شادمان","خسته","نگران"]',1,2),
('متهور','بسیار بی‌باک و جسور','["ترسو","بی‌باک","محتاط","خاموش"]',1,2),
('کاهل','تنبل و سست در کار','["کوشا","تنبل","چابک","دقیق"]',1,1),
('ممتنع','دشوار یا ناممکن برای انجام','["آسان","ناممکن","سودمند","معمولی"]',1,3),
('وجیز','کوتاه و مختصر','["طولانی","مختصر","پیچیده","پراکنده"]',1,2),
('فصیح','شیوا و روشن در بیان','["گنگ","شیوا","پرحرف","آرام"]',1,2),
('سدید','درست و استوار','["نادرست","استوار","ناقص","بی‌پایه"]',1,3),
('ملال','دل‌گرفتگی و افسردگی','["شور","دل‌گرفتگی","هیجان","امید"]',1,1),
('مکث','درنگ و ایست کوتاه','["شتاب","درنگ","حرکت","آغاز"]',1,1),
('مداومت','پیوستگی و ادامه‌دادن کار','["توقف","پیوستگی","فراموشی","تغییر"]',1,2),
('ناشکیبا','بی‌صبر و کم‌طاقت','["صبور","کم‌طاقت","آرام","بردبار"]',1,1),
('مستحکم','محکم و پابرجا','["سست","پابرجا","شکننده","موقت"]',1,1),
('مکفی','کافی و بسنده','["ناکافی","بسنده","اضافی","ناقص"]',1,2),
('ممتاز','برتر و برجسته','["معمولی","برجسته","ضعیف","ناشناخته"]',1,1),
('مغتنم','ارزشمند و فرصت‌شمار','["بی‌ارزش","ارزشمند","بی‌فایده","ناچیز"]',1,3),
('مستتر','پنهان و نهفته','["آشکار","پنهان","پیدا","نمایان"]',1,2),
('مبذول','صرف‌شده یا به‌کارگرفته‌شده','["پنهان‌شده","صرف‌شده","دریافت‌شده","فراموش‌شده"]',1,3),
('مغایر','ناسازگار و مخالف','["همسان","ناسازگار","مشابه","همراه"]',1,2),
('مؤثر','دارای اثر و نتیجه‌بخش','["بی‌اثر","نتیجه‌بخش","خنثی","نامعلوم"]',1,1),
('موقر','سنگین و باوقار','["سبک‌سر","باوقار","شتابان","پریشان"]',1,2)
on conflict(word) do nothing;