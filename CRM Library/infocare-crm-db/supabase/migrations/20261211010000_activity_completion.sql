-- Optional additive migration: first-class completion tracking on public.activities.
-- Safe to run multiple times; backend also falls back gracefully if not yet applied.

alter table public.activities
  add column if not exists is_completed boolean not null default false,
  add column if not exists completed_at timestamptz;
