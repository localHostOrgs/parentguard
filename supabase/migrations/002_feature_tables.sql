create table public.rules (
  id uuid primary key default gen_random_uuid(),
  device_id uuid not null references public.devices (id) on delete cascade,
  app_category text not null,
  daily_limit_minutes integer check (daily_limit_minutes >= 0),
  schedule jsonb,
  created_at timestamptz not null default now()
);

create table public.usage_summaries (
  id uuid primary key default gen_random_uuid(),
  device_id uuid not null references public.devices (id) on delete cascade,
  summary_date date not null,
  category_totals jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (device_id, summary_date)
);

create table public.location_shares (
  device_id uuid primary key references public.devices (id) on delete cascade,
  enabled boolean not null default false,
  last_lat double precision,
  last_lng double precision,
  updated_at timestamptz not null default now()
);

create table public.screen_share_sessions (
  id uuid primary key default gen_random_uuid(),
  device_id uuid not null references public.devices (id) on delete cascade,
  requested_by uuid not null references auth.users (id),
  status text not null default 'requested' check (status in ('requested','approved','declined','active','ended','expired')),
  requested_at timestamptz not null default now(),
  approved_at timestamptz,
  ended_at timestamptz
);

-- one open session per device
create unique index screen_share_one_open_per_device on public.screen_share_sessions (device_id) where status in ('requested', 'approved', 'active');

create table public.alerts (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  device_id uuid references public.devices (id) on delete cascade,
  type text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create table public.consent_records (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  device_id uuid references public.devices (id) on delete cascade,
  user_id uuid not null references auth.users (id),
  feature text not null check (feature in ('usage_summaries', 'location_sharing', 'screen_sharing')),
  granted_at timestamptz not null default now()
);

create table public.retention_config (
  table_name text primary key,
  retain_days integer not null check (retain_days > 0)
);

create table public.rate_limits (
  key text not null,
  hit_at timestamptz not null default now()
);
create index rate_limits_key_hit_at_idx on public.rate_limits (key, hit_at);