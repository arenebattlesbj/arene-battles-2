-- Arène : tournois à élimination directe (8 ou 16 candidats), duels enregistrés & finales en direct,
-- paiements Mobile Money (FedaPay / KkiaPay) et journal comptable en ajout seul (FCFA entiers).

create table tournaments (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(title) between 3 and 120),
  category text not null check (length(category) between 2 and 60),
  organizer_name text not null default 'Arène' check (length(organizer_name) between 1 and 80),
  organizer_type text not null default 'ARENE' check (organizer_type in ('ARENE', 'B2B_PARTNER')),
  slots_count integer not null check (slots_count in (8, 16)),
  entry_fee_fcfa integer not null default 0 check (entry_fee_fcfa >= 0),
  guaranteed_prize_fcfa integer not null default 0 check (guaranteed_prize_fcfa >= 0),
  arene_commission_bps integer not null default 2500 check (arene_commission_bps between 0 and 5000),
  b2b_package_fcfa integer not null default 0 check (b2b_package_fcfa >= 0),
  status text not null default 'DRAFT' check (status in ('DRAFT', 'REGISTRATION', 'LIVE', 'ENDED', 'CANCELLED')),
  current_round integer not null default 1 check (current_round >= 1),
  winner_user_id text,
  starts_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz not null default now()
);

create index tournaments_status_created on tournaments (status, created_at desc);

create table tournament_entries (
  id uuid primary key default gen_random_uuid(),
  tournament_id uuid not null references tournaments (id) on delete cascade,
  user_id text not null,
  display_name text not null check (length(display_name) between 1 and 80),
  video_url text,
  seed integer check (seed >= 1),
  entry_status text not null default 'PENDING' check (entry_status in ('PENDING', 'PAID', 'VALIDATED', 'REJECTED', 'ELIMINATED', 'CHAMPION')),
  entry_payment_id uuid,
  created_at timestamptz not null default now(),
  unique (tournament_id, user_id)
);

create index tournament_entries_tournament_status on tournament_entries (tournament_id, entry_status);

create table tournament_matches (
  id uuid primary key default gen_random_uuid(),
  tournament_id uuid not null references tournaments (id) on delete cascade,
  round_number integer not null check (round_number >= 1),
  match_order integer not null check (match_order >= 1),
  stage_name text not null check (stage_name in ('ROUND_OF_16', 'QUARTERFINAL', 'SEMIFINAL', 'FINAL')),
  mode text not null check (mode in ('RECORDED', 'LIVE')),
  creator_a text,
  creator_b text,
  video_a_url text,
  video_b_url text,
  battle_id text references battles (id),
  votes_a integer not null default 0 check (votes_a >= 0),
  votes_b integer not null default 0 check (votes_b >= 0),
  winner_side text check (winner_side in ('A', 'B')),
  winner_user_id text,
  status text not null default 'PENDING' check (status in ('PENDING', 'OPEN', 'REVEALED')),
  vote_closes_at timestamptz,
  revealed_at timestamptz,
  unique (tournament_id, round_number, match_order)
);

create index tournament_matches_tournament_round on tournament_matches (tournament_id, round_number, match_order);

-- Un vote gratuit par compte et par appareil sur chaque duel enregistré du tournoi (D-007, D-011).
create table tournament_match_votes (
  match_id uuid not null references tournament_matches (id) on delete cascade,
  user_id text not null,
  device_id text not null,
  side text not null check (side in ('A', 'B')),
  cast_at timestamptz not null default now(),
  constraint tournament_votes_one_per_account unique (match_id, user_id),
  constraint tournament_votes_one_per_device unique (match_id, device_id)
);

create table mobile_money_payments (
  id uuid primary key default gen_random_uuid(),
  idempotency_key text not null unique,
  provider text not null check (provider in ('FEDAPAY', 'KKIAPAY', 'SANDBOX')),
  provider_tx_id text unique,
  purpose text not null check (purpose in ('WALLET_TOPUP', 'TOURNAMENT_ENTRY', 'B2B_PACKAGE')),
  user_id text not null,
  tournament_id uuid references tournaments (id),
  amount_fcfa integer not null check (amount_fcfa > 0),
  provider_fee_fcfa integer not null default 0 check (provider_fee_fcfa >= 0),
  arene_revenue_fcfa integer not null default 0 check (arene_revenue_fcfa >= 0),
  prize_pool_fcfa integer not null default 0 check (prize_pool_fcfa >= 0),
  phone_number text not null,
  status text not null default 'PENDING' check (status in ('PENDING', 'SUCCEEDED', 'FAILED', 'CANCELLED')),
  checkout_url text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  confirmed_at timestamptz
);

create index mobile_money_payments_user_created on mobile_money_payments (user_id, created_at desc);
create index mobile_money_payments_status_created on mobile_money_payments (status, created_at desc);

-- Journal comptable strictement en ajout seul : 1 crédit = 1 FCFA.
create table wallet_ledger (
  id bigint generated always as identity primary key,
  user_id text not null,
  entry_type text not null check (entry_type in ('TOPUP', 'GIFT_SENT', 'GIFT_RECEIVED', 'ENTRY_FEE', 'PRIZE_PAYOUT', 'REFUND')),
  amount_credits integer not null check (amount_credits <> 0),
  reference_id text not null,
  idempotency_key text not null unique,
  battle_id text,
  tournament_id uuid references tournaments (id),
  created_at timestamptz not null default now()
);

create index wallet_ledger_user_created on wallet_ledger (user_id, created_at desc);

create function wallet_ledger_append_only() returns trigger
language plpgsql as $$
begin
  raise exception 'wallet_ledger est en ajout seul : une écriture comptable ne se modifie ni ne se supprime';
end
$$;

create trigger wallet_ledger_append_only
before update or delete on wallet_ledger
for each row execute function wallet_ledger_append_only();
