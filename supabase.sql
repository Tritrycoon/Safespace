-- SafeSpace server setup. Run this once in Supabase: SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.

-- ===== tables =====
create table if not exists public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  created_at timestamptz not null default now()
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null default auth.uid() references auth.users on delete cascade,
  author_name text not null check (char_length(author_name) between 1 and 60),
  kind text not null check (kind in ('text','photo','audio','video')),
  title text not null default '' check (char_length(title) <= 120),
  body text not null default '' check (char_length(body) <= 3000),
  media_path text,
  media_name text,
  media_type text,
  created_at timestamptz not null default now()
);
create index if not exists posts_created_idx on public.posts (created_at desc);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null default auth.uid() references auth.users on delete cascade,
  recipient_id uuid not null references auth.users on delete cascade,
  body text not null default '' check (char_length(body) <= 1000),
  media_path text,
  media_type text,
  created_at timestamptz not null default now()
);
create index if not exists messages_sender_idx on public.messages (sender_id, created_at desc);
create index if not exists messages_recipient_idx on public.messages (recipient_id, created_at desc);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references auth.users on delete cascade,
  post_id uuid references public.posts on delete cascade,
  reason text not null default '' check (char_length(reason) <= 300),
  created_at timestamptz not null default now()
);

-- ===== row level security =====
alter table public.profiles enable row level security;
alter table public.posts    enable row level security;
alter table public.messages enable row level security;
alter table public.reports  enable row level security;

drop policy if exists "profiles read"   on public.profiles;
drop policy if exists "profiles insert" on public.profiles;
drop policy if exists "profiles update" on public.profiles;
create policy "profiles read"   on public.profiles for select to authenticated using (true);
create policy "profiles insert" on public.profiles for insert to authenticated with check (id = auth.uid());
create policy "profiles update" on public.profiles for update to authenticated using (id = auth.uid());

drop policy if exists "posts read"   on public.posts;
drop policy if exists "posts insert" on public.posts;
drop policy if exists "posts delete" on public.posts;
create policy "posts read"   on public.posts for select to authenticated using (true);
create policy "posts insert" on public.posts for insert to authenticated with check (author_id = auth.uid());
create policy "posts delete" on public.posts for delete to authenticated using (author_id = auth.uid());

drop policy if exists "messages read"   on public.messages;
drop policy if exists "messages insert" on public.messages;
create policy "messages read"   on public.messages for select to authenticated using (sender_id = auth.uid() or recipient_id = auth.uid());
create policy "messages insert" on public.messages for insert to authenticated with check (sender_id = auth.uid());

drop policy if exists "reports insert" on public.reports;
create policy "reports insert" on public.reports for insert to authenticated with check (reporter_id = auth.uid());

-- ===== storage buckets =====
-- public-media : songs, videos, photos in public posts (anyone can play/download)
-- voice        : voice messages (only sender and recipient)
-- private      : your private journal sync (only you)
insert into storage.buckets (id, name, public, file_size_limit) values
  ('public-media', 'public-media', true,  31457280),
  ('voice',        'voice',        false, 5242880),
  ('private',      'private',      false, 10485760)
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit;

-- public-media: write/delete only inside your own folder
drop policy if exists "pm insert" on storage.objects;
drop policy if exists "pm delete" on storage.objects;
create policy "pm insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'public-media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "pm delete" on storage.objects for delete to authenticated
  using (bucket_id = 'public-media' and (storage.foldername(name))[1] = auth.uid()::text);

-- voice: sender writes to own folder; sender and recipient can read
drop policy if exists "voice insert" on storage.objects;
drop policy if exists "voice read"   on storage.objects;
create policy "voice insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'voice' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "voice read" on storage.objects for select to authenticated
  using (bucket_id = 'voice' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or exists (select 1 from public.messages m where m.media_path = storage.objects.name and m.recipient_id = auth.uid())
  ));

-- private: only the owner (folder = your user id)
drop policy if exists "private read"   on storage.objects;
drop policy if exists "private insert" on storage.objects;
drop policy if exists "private update" on storage.objects;
drop policy if exists "private delete" on storage.objects;
create policy "private read"   on storage.objects for select to authenticated
  using (bucket_id = 'private' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "private insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'private' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "private update" on storage.objects for update to authenticated
  using (bucket_id = 'private' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "private delete" on storage.objects for delete to authenticated
  using (bucket_id = 'private' and (storage.foldername(name))[1] = auth.uid()::text);
