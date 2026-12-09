-- Reference: Parentguard proposal doc section 7

create table public.families(
    id  uuid primary key default gen_random_uuid(),
    f_name    text not null,
    created_by  uuid not null references auth.users (id),
    created_at  timestamp not null default now()
);

create table public.family_members(
    id  uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families (id) on delete cascade,
    user_id uuid not null references auth.users (id) on delete cascade,
    role text not null check(role in ('parent', 'child')),
    created_at timestamptz not null default now(),
    unique(family_id, user_id)
);

create table public.devices(
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families (id) on delete cascade,
    child_user_id uuid not null references auth.users (id) on delete cascade,
    platform text not null,
    app_version text,
    status text not null default 'active',
    created_at timestamptz not null default now()
);

create table public.pairing_codes(
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families (id) on delete cascade,
    created_by uuid not null references auth.users (id),
    code_hash text not null unique,
    expires_at timestamptz not null,
    used_at timestamptz,
    created_at timestamptz not null default now()
);

