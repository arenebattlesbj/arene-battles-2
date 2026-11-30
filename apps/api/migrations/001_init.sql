-- Arène : schéma initial. Batailles, journal des événements officiels, votes du public, notes du jury.

create table battles (
  id text primary key,
  creator_a text not null,
  creator_b text not null,
  jurors text[] not null check (cardinality(jurors) between 2 and 3),
  final_tier_min_supporters integer not null check (final_tier_min_supporters >= 1),
  status text not null,
  created_at timestamptz not null default now()
);

-- Événements officiels : un numéro unique par bataille, enregistrés dans l'ordre, jamais modifiés.
create table battle_events (
  battle_id text not null references battles (id),
  seq integer not null check (seq >= 1),
  type text not null,
  event jsonb not null,
  at timestamptz not null,
  primary key (battle_id, seq)
);

create function battle_events_append_only() returns trigger
language plpgsql as $$
begin
  raise exception 'battle_events est en ajout seul : un événement officiel ne se modifie ni ne se supprime';
end
$$;

create trigger battle_events_append_only
before update or delete on battle_events
for each row execute function battle_events_append_only();

-- Votes du public : un par compte et par manche, un par téléphone et par manche (D-011).
-- Une manche rejouée efface ses votes (D-019) ; la trace reste dans battle_events (ROUND_REPLAYED).
create table votes (
  battle_id text not null references battles (id),
  round integer not null check (round >= 1),
  user_id text not null,
  device_id text not null,
  side text not null check (side in ('A', 'B')),
  cast_at timestamptz not null,
  constraint votes_one_per_account unique (battle_id, round, user_id),
  constraint votes_one_per_device unique (battle_id, round, device_id)
);

create table jury_scores (
  battle_id text not null references battles (id),
  round integer not null check (round >= 1),
  juror_id text not null,
  score_a integer not null check (score_a between 0 and 10),
  score_b integer not null check (score_b between 0 and 10),
  updated_at timestamptz not null,
  primary key (battle_id, round, juror_id)
);
