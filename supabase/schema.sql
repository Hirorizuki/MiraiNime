-- ==========================================
-- MIRAINIME — SUPABASE SCHEMA (PHASE 3)
-- ==========================================

-- 1. PROFILES (Sinkron otomatis dengan auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. USER SETTINGS (Preferensi player & app)
create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  default_quality text not null default '720p' check (default_quality in ('360p', '480p', '720p', '1080p')),
  auto_next boolean not null default true,
  data_saver boolean not null default false,
  updated_at timestamptz not null default now()
);

-- 3. WATCHLIST (Daftar tonton nanti)
create table if not exists public.watchlist (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  movie_id text not null,
  title text not null,
  poster text,
  type text,
  added_at timestamptz not null default now(),
  unique (user_id, movie_id)
);

-- 4. FAVORITES (Anime favorit)
create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  movie_id text not null,
  title text not null,
  poster text,
  added_at timestamptz not null default now(),
  unique (user_id, movie_id)
);

-- 5. WATCH HISTORY (Riwayat & Resume Watching)
create table if not exists public.watch_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  movie_id text not null,
  episode_id text not null,
  episode_index integer,
  title text not null,
  poster text,
  position_seconds integer not null default 0 check (position_seconds >= 0),
  duration_seconds integer not null default 0 check (duration_seconds >= 0),
  updated_at timestamptz not null default now(),
  unique (user_id, episode_id)
);

-- 6. API TOKENS (Internal Backend Vercel ONLY — tertutup dari client)
create table if not exists public.api_tokens (
  key text primary key check (key in ('guest', 'service')),
  token text not null,
  refresh_token text,
  expires_at bigint,
  refresh_after bigint,
  updated_at timestamptz not null default now()
);

-- ==========================================
-- INDEXES (Biar query Library & History ngebut)
-- ==========================================
create index if not exists idx_watchlist_user_added
  on public.watchlist (user_id, added_at desc);

create index if not exists idx_favorites_user_added
  on public.favorites (user_id, added_at desc);

create index if not exists idx_watch_history_user_updated
  on public.watch_history (user_id, updated_at desc);

create index if not exists idx_watch_history_user_movie
  on public.watch_history (user_id, movie_id);

-- ==========================================
-- HELPER FUNCTION & TRIGGER: updated_at
-- ==========================================
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_user_settings_updated_at on public.user_settings;
create trigger trg_user_settings_updated_at
  before update on public.user_settings
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_watch_history_updated_at on public.watch_history;
create trigger trg_watch_history_updated_at
  before update on public.watch_history
  for each row execute function public.handle_updated_at();

-- ==========================================
-- TRIGGER: Auto-create profile & settings saat user baru daftar
-- (Berlaku untuk Email+Password maupun Google OAuth)
-- ==========================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  v_display_name text;
  v_avatar text;
begin
  v_display_name := coalesce(
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    new.raw_user_meta_data ->> 'display_name',
    split_part(new.email, '@', 1)
  );
  v_avatar := coalesce(
    new.raw_user_meta_data ->> 'avatar_url',
    new.raw_user_meta_data ->> 'picture',
    ''
  );

  insert into public.profiles (id, display_name, avatar_url)
  values (new.id, v_display_name, v_avatar)
  on conflict (id) do nothing;

  insert into public.user_settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ==========================================
-- ROW LEVEL SECURITY (RLS)
-- ==========================================
alter table public.profiles enable row level security;
alter table public.user_settings enable row level security;
alter table public.watchlist enable row level security;
alter table public.favorites enable row level security;
alter table public.watch_history enable row level security;
alter table public.api_tokens enable row level security;

-- Profiles: user cuma boleh baca & edit profil sendiri
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- User Settings: CRUD milik sendiri
drop policy if exists "user_settings_all_own" on public.user_settings;
create policy "user_settings_all_own"
  on public.user_settings for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Watchlist: CRUD milik sendiri
drop policy if exists "watchlist_all_own" on public.watchlist;
create policy "watchlist_all_own"
  on public.watchlist for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Favorites: CRUD milik sendiri
drop policy if exists "favorites_all_own" on public.favorites;
create policy "favorites_all_own"
  on public.favorites for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Watch History: CRUD milik sendiri
drop policy if exists "watch_history_all_own" on public.watch_history;
create policy "watch_history_all_own"
  on public.watch_history for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- api_tokens: SENGAJA tidak diberi policy untuk anon/authenticated.
-- Hanya backend Vercel (SUPABASE_SERVICE_ROLE_KEY) yang bypass RLS.
