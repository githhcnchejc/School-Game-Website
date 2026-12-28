-- Persistent Bright Bee player economy and inventory.
-- Existing coin totals are preserved; only adds empty inventory arrays when absent.
alter table public.bright_bee_stats
  add column if not exists inventory jsonb not null default '[]'::jsonb,
  add column if not exists storage jsonb not null default '[]'::jsonb,
  add column if not exists equipped jsonb not null default '[]'::jsonb;
alter table public.bright_bee_stats
  add constraint bright_bee_inventory_is_array check(jsonb_typeof(inventory)='array'),
  add constraint bright_bee_storage_is_array check(jsonb_typeof(storage)='array'),
  add constraint bright_bee_equipped_is_array check(jsonb_typeof(equipped)='array');
-- Client has no direct write policy; inventory/coins are only changed via authenticated Edge Function.
