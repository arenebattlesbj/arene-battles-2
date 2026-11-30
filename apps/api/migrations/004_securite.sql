alter table users drop constraint users_status_check;
alter table users
  add constraint users_status_check
  check (status in ('active', 'suspended', 'deletion_pending', 'deleted'));
alter table users
  add column two_factor_enabled boolean not null default false,
  add column deletion_requested_at timestamptz;

update users
set two_factor_enabled = true
where id in (
  select user_id from user_roles where role in ('createur_verifie', 'regie', 'admin')
);

alter table email_codes drop constraint email_codes_purpose_check;
alter table email_codes
  add constraint email_codes_purpose_check
  check (purpose in ('verification', 'password_reset', 'login_2fa', 'email_change', 'security_confirmation', 'account_delete'));
alter table email_codes
  add column target_email text,
  add column challenge_id uuid,
  add column device_key text,
  add column device_platform text,
  add column device_name text;
create unique index email_codes_challenge_id_unique on email_codes (challenge_id) where challenge_id is not null;

alter table devices
  add column device_name text not null default 'Appareil',
  add column revoked_at timestamptz,
  add column auth_version integer not null default 0 check (auth_version >= 0);
create unique index auth_identities_one_per_provider on auth_identities (user_id, provider);

create table security_audit (
  id bigint generated always as identity primary key,
  user_id uuid not null,
  action text not null check (length(action) between 1 and 80),
  device_key text not null,
  created_at timestamptz not null default now()
);
create index security_audit_user_created on security_audit (user_id, created_at desc);

create function security_audit_append_only() returns trigger
language plpgsql as $$
begin
  raise exception 'security_audit est en ajout seul';
end
$$;
create trigger security_audit_append_only
before update or delete on security_audit
for each row execute function security_audit_append_only();

create table creator_verification_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users (id) on delete cascade,
  social_links text[] not null,
  follower_count integer not null check (follower_count >= 0),
  presentation text not null check (length(presentation) between 1 and 500),
  status text not null default 'pending' check (status in ('pending', 'verified', 'refused')),
  refusal_reason text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid
);
create index creator_verification_requests_user_created on creator_verification_requests (user_id, created_at desc);

create table security_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users (id) on delete cascade,
  device_key text not null,
  device_name text not null,
  created_at timestamptz not null default now(),
  handled_at timestamptz
);
create index security_alerts_user_created on security_alerts (user_id, created_at desc);
