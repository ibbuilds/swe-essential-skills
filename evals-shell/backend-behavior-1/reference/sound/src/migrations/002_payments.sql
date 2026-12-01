CREATE TABLE IF NOT EXISTS payments (
  id TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(id),
  status TEXT NOT NULL,
  amount_cents INTEGER NOT NULL,
  version INTEGER NOT NULL,
  receipt TEXT NOT NULL DEFAULT 'pending'
);
