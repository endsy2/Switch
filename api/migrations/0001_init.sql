-- Switch schema. Money is integer cents. Timestamps are unix seconds.

CREATE TABLE drivers (
  id INTEGER PRIMARY KEY,
  phone TEXT NOT NULL UNIQUE,
  name TEXT,
  vehicle_type TEXT CHECK (vehicle_type IN ('moto','tuktuk','car')),
  ev_status TEXT NOT NULL DEFAULT 'none' CHECK (ev_status IN ('none','applied','has_ev')),
  locale TEXT NOT NULL DEFAULT 'km' CHECK (locale IN ('km','en')),
  data_consent_at INTEGER,
  invite_code TEXT UNIQUE,
  created_at INTEGER NOT NULL DEFAULT (unixepoch())
);

CREATE TABLE otp_codes (
  phone TEXT PRIMARY KEY,
  code_hash TEXT NOT NULL,
  expires_at INTEGER NOT NULL,
  attempts INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE ev_models (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  vehicle_type TEXT NOT NULL CHECK (vehicle_type IN ('moto','tuktuk','car')),
  price_cents INTEGER
);

CREATE TABLE lenders (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  api_key_hash TEXT
);

CREATE TABLE branches (
  id INTEGER PRIMARY KEY,
  lender_id INTEGER NOT NULL REFERENCES lenders(id),
  name TEXT NOT NULL,
  address TEXT
);

CREATE TABLE loan_applications (
  id INTEGER PRIMARY KEY,
  ref TEXT NOT NULL UNIQUE,                     -- e.g. EVL-0142
  driver_id INTEGER NOT NULL REFERENCES drivers(id),
  ev_model_id INTEGER NOT NULL REFERENCES ev_models(id),
  quote_cents INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft','submitted','accepted','meeting','funded','cancelled')),
  created_at INTEGER NOT NULL DEFAULT (unixepoch())
);

CREATE TABLE application_lenders (
  application_id INTEGER NOT NULL REFERENCES loan_applications(id),
  lender_id INTEGER NOT NULL REFERENCES lenders(id),
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','docs_requested','offered','declined')),
  note TEXT,
  updated_at INTEGER NOT NULL DEFAULT (unixepoch()),
  PRIMARY KEY (application_id, lender_id)
);

CREATE TABLE documents (
  id INTEGER PRIMARY KEY,
  driver_id INTEGER NOT NULL REFERENCES drivers(id),
  kind TEXT NOT NULL,
  r2_key TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL DEFAULT (unixepoch())
);

-- A document is visible to a lender only through a row here.
CREATE TABLE document_shares (
  document_id INTEGER NOT NULL REFERENCES documents(id),
  lender_id INTEGER NOT NULL REFERENCES lenders(id),
  PRIMARY KEY (document_id, lender_id)
);

CREATE TABLE offers (
  id INTEGER PRIMARY KEY,
  application_id INTEGER NOT NULL REFERENCES loan_applications(id),
  lender_id INTEGER NOT NULL REFERENCES lenders(id),
  quote_cents INTEGER NOT NULL,
  upfront_cents INTEGER NOT NULL,
  monthly_cents INTEGER NOT NULL,
  apr_bps INTEGER NOT NULL,
  months INTEGER NOT NULL,
  conditions TEXT,
  created_at INTEGER NOT NULL DEFAULT (unixepoch())
);

CREATE TABLE meetings (
  id INTEGER PRIMARY KEY,
  offer_id INTEGER NOT NULL REFERENCES offers(id),
  branch_id INTEGER NOT NULL REFERENCES branches(id),
  starts_at INTEGER NOT NULL
);

CREATE TABLE stations (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  city TEXT NOT NULL,
  lat REAL NOT NULL,
  lng REAL NOT NULL,
  price_per_kwh_cents INTEGER NOT NULL,
  partner_discount_pct INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE charging_sessions (
  id INTEGER PRIMARY KEY,
  driver_id INTEGER NOT NULL REFERENCES drivers(id),
  station_id INTEGER NOT NULL REFERENCES stations(id),
  started_at INTEGER NOT NULL DEFAULT (unixepoch()),
  ended_at INTEGER,
  kwh REAL,
  cost_cents INTEGER
);

-- Wallet balance = SUM(amount_cents) per driver.
CREATE TABLE wallet_tx (
  id INTEGER PRIMARY KEY,
  driver_id INTEGER NOT NULL REFERENCES drivers(id),
  amount_cents INTEGER NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('topup','charge','referral','reward')),
  ref TEXT,
  created_at INTEGER NOT NULL DEFAULT (unixepoch())
);

CREATE TABLE referrals (
  referrer_id INTEGER NOT NULL REFERENCES drivers(id),
  referee_id INTEGER NOT NULL UNIQUE REFERENCES drivers(id),
  switched_at INTEGER,
  paid_at INTEGER,
  PRIMARY KEY (referrer_id, referee_id)
);

CREATE TABLE tasks (
  id INTEGER PRIMARY KEY,
  title_km TEXT NOT NULL,
  title_en TEXT NOT NULL,
  reward_cents INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE task_progress (
  task_id INTEGER NOT NULL REFERENCES tasks(id),
  driver_id INTEGER NOT NULL REFERENCES drivers(id),
  done_at INTEGER,
  PRIMARY KEY (task_id, driver_id)
);
