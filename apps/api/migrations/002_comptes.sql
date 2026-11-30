create table users (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  email_verified_at timestamptz,
  password_hash text not null default '',
  pseudo text not null,
  phone text,
  status text not null default 'active' check (status in ('active', 'suspended')),
  created_at timestamptz not null default now(),
  constraint users_email_lowercase check (email = lower(email))
);

create unique index users_email_unique on users (lower(email));
create unique index users_pseudo_unique on users (lower(pseudo));
create unique index users_phone_unique on users (phone) where phone is not null;

create table auth_identities (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users (id) on delete cascade,
  provider text not null check (provider in ('google', 'facebook')),
  provider_id text not null,
  created_at timestamptz not null default now(),
  unique (provider, provider_id)
);

create table email_codes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users (id) on delete cascade,
  code_hash text not null,
  purpose text not null check (purpose in ('verification', 'password_reset')),
  expires_at timestamptz not null,
  attempts integer not null default 0 check (attempts between 0 and 5),
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);

create index email_codes_user_purpose_created on email_codes (user_id, purpose, created_at desc);

create table devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users (id) on delete cascade,
  device_key text not null,
  platform text not null default 'unknown',
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  unique (user_id, device_key)
);

create index devices_key_first_seen on devices (device_key, first_seen_at);

create table refresh_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users (id) on delete cascade,
  device_id uuid not null references devices (id),
  token_hash text not null unique,
  family_id uuid not null,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  replaced_by uuid references refresh_tokens (id),
  created_at timestamptz not null default now()
);

create index refresh_tokens_family on refresh_tokens (family_id);

create table user_roles (
  user_id uuid not null references users (id) on delete cascade,
  role text not null check (role in ('membre', 'createur_verifie', 'regie', 'admin')),
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);
