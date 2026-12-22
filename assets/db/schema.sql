-- TailorPro database schema v1  (SQLite / SQLCipher)
-- Conventions
--   * Money: INTEGER whole PKR. Refunds are NEGATIVE payments.
--   * Lengths: INTEGER quarter-inches (10.5 in = 42). Avoids float errors; ¼/½ keypad maps directly.
--   * Timestamps: INTEGER epoch milliseconds (UTC). Due dates: TEXT 'YYYY-MM-DD' (local calendar day).
--   * Soft delete (recycle bin): deleted_at NOT NULL; purged after 30 days by the app.
--   * Balances are DERIVED (never stored): see views at the bottom.
-- Applied by the app on first run; PRAGMA user_version = 1.

PRAGMA foreign_keys = ON;

-- ---------- settings (key/value) ----------
CREATE TABLE settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
-- seeded keys: language ('ur'|'en'), urgent_charge (PKR), extended_discount (PKR),
--              next_customer_no, next_order_no, next_receipt_no, pin_fail_count, pin_locked_until

-- ---------- customers ----------
CREATE TABLE customers (
  id          INTEGER PRIMARY KEY,
  code        TEXT    NOT NULL UNIQUE,          -- 'C-00001' shown to tailor
  name        TEXT    NOT NULL,                 -- as typed (Urdu or Roman)
  name_key    TEXT    NOT NULL,                 -- normalised Roman Urdu tokens, space separated
  name_skel   TEXT    NOT NULL,                 -- consonant skeleton PER WORD ('mhmd bt') for fuzzy fallback
  phone       TEXT,                             -- as typed
  phone_digits TEXT,                            -- digits only, 03xx... form
  address     TEXT,
  notes       TEXT,
  created_at  INTEGER NOT NULL,
  updated_at  INTEGER NOT NULL,
  deleted_at  INTEGER
);
CREATE INDEX idx_cust_name_key  ON customers(name_key)   WHERE deleted_at IS NULL;
CREATE INDEX idx_cust_name_skel ON customers(name_skel)  WHERE deleted_at IS NULL;
CREATE INDEX idx_cust_phone     ON customers(phone_digits) WHERE deleted_at IS NULL;
CREATE INDEX idx_cust_deleted   ON customers(deleted_at) WHERE deleted_at IS NOT NULL;

-- ---------- person profiles (customer + family members) ----------
CREATE TABLE persons (
  id          INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  name        TEXT    NOT NULL,
  name_key    TEXT    NOT NULL,
  relation    TEXT,                             -- self | son | brother | ... (free text)
  is_primary  INTEGER NOT NULL DEFAULT 0,       -- 1 = the customer himself
  created_at  INTEGER NOT NULL,
  deleted_at  INTEGER
);
CREATE INDEX idx_person_cust ON persons(customer_id);

-- ---------- garment templates ----------
CREATE TABLE garments (
  id        INTEGER PRIMARY KEY,
  key       TEXT NOT NULL UNIQUE,               -- kameez, shalwar, waskat, pant, shirt, coat, sherwani, custom_*
  name_ur   TEXT NOT NULL,
  name_ru   TEXT NOT NULL,
  is_builtin INTEGER NOT NULL DEFAULT 1,
  sort_order INTEGER NOT NULL DEFAULT 0,
  hidden    INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE garment_fields (                   -- measurement fields (tailor can add/hide/rename)
  id        INTEGER PRIMARY KEY,
  garment_id INTEGER NOT NULL REFERENCES garments(id) ON DELETE CASCADE,
  key       TEXT NOT NULL,                      -- lambai, teera, bazu, chhati ...
  label_ur  TEXT NOT NULL,
  label_ru  TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  hidden    INTEGER NOT NULL DEFAULT 0,
  UNIQUE (garment_id, key)
);

CREATE TABLE garment_style_groups (             -- style options (gala style, pockets, ...)
  id        INTEGER PRIMARY KEY,
  garment_id INTEGER NOT NULL REFERENCES garments(id) ON DELETE CASCADE,
  key       TEXT NOT NULL,
  label_ur  TEXT NOT NULL,
  label_ru  TEXT NOT NULL,
  choices_json TEXT NOT NULL DEFAULT '[]',      -- [{"key":"..","ur":"..","ru":".."}]
  sort_order INTEGER NOT NULL DEFAULT 0,
  hidden    INTEGER NOT NULL DEFAULT 0,
  UNIQUE (garment_id, key)
);

-- ---------- measurements (versioned) ----------
CREATE TABLE measurements (
  id          INTEGER PRIMARY KEY,
  person_id   INTEGER NOT NULL REFERENCES persons(id) ON DELETE CASCADE,
  garment_id  INTEGER NOT NULL REFERENCES garments(id),
  version_no  INTEGER NOT NULL,                 -- 1,2,3 ... per (person, garment)
  measured_at INTEGER NOT NULL,
  values_json TEXT NOT NULL,                    -- {"lambai":120,"chhati":168,...} quarter-inches
  styles_json TEXT NOT NULL DEFAULT '{}',       -- {"gala":"band","jaib":"two",...}
  fit         TEXT CHECK (fit IN ('tang','normal','dheela')),
  notes       TEXT,
  UNIQUE (person_id, garment_id, version_no)
);
-- latest version lookup = highest version_no for (person, garment)  (covered by the UNIQUE index)

-- ---------- orders ----------
CREATE TABLE orders (
  id           INTEGER PRIMARY KEY,
  order_no     TEXT NOT NULL UNIQUE,            -- 'O-000001'
  customer_id  INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  category     TEXT NOT NULL DEFAULT 'normal' CHECK (category IN ('normal','urgent','extended')),
  status       TEXT NOT NULL DEFAULT 'pending'
               CHECK (status IN ('pending','in_progress','ready','collected','cancelled')),
  order_date   TEXT NOT NULL,                   -- 'YYYY-MM-DD'
  due_date     TEXT NOT NULL,                   -- editable
  items_total  INTEGER NOT NULL DEFAULT 0,      -- sum(item qty*price) at last save
  urgent_charge INTEGER NOT NULL DEFAULT 0,     -- copied from settings at creation, editable
  discount     INTEGER NOT NULL DEFAULT 0,      -- extended-timeline discount
  total        INTEGER NOT NULL DEFAULT 0,      -- items_total + urgent_charge - discount
  notes        TEXT,
  cancel_note  TEXT,                            -- refund recorded | kept as credit
  created_at   INTEGER NOT NULL,
  updated_at   INTEGER NOT NULL,
  completed_at INTEGER                          -- set when status -> ready/collected
);
CREATE INDEX idx_orders_cust      ON orders(customer_id, order_date DESC);
CREATE INDEX idx_orders_status_due ON orders(status, due_date);
CREATE INDEX idx_orders_due       ON orders(due_date);
CREATE INDEX idx_orders_cat       ON orders(category, status);

CREATE TABLE order_items (
  id           INTEGER PRIMARY KEY,
  order_id     INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  person_id    INTEGER NOT NULL REFERENCES persons(id),
  garment_id   INTEGER NOT NULL REFERENCES garments(id),
  qty          INTEGER NOT NULL DEFAULT 1 CHECK (qty > 0),
  unit_price   INTEGER NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
  -- immutable snapshot (MEA-08): later edits to measurements never change this
  snap_values_json TEXT NOT NULL,
  snap_styles_json TEXT NOT NULL DEFAULT '{}',
  snap_fit     TEXT,
  snap_measurement_id INTEGER,                  -- which version it was copied from (info only)
  cloth_source TEXT NOT NULL DEFAULT 'tailor' CHECK (cloth_source IN ('tailor','customer')),
  instructions TEXT
);
CREATE INDEX idx_items_order ON order_items(order_id);
CREATE INDEX idx_items_person ON order_items(person_id);

-- ---------- payments (khata) ----------
CREATE TABLE payments (
  id          INTEGER PRIMARY KEY,
  receipt_no  TEXT NOT NULL UNIQUE,             -- 'R-000001'
  customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  order_id    INTEGER REFERENCES orders(id) ON DELETE SET NULL,
  amount      INTEGER NOT NULL CHECK (amount <> 0),   -- negative = refund
  method      TEXT NOT NULL CHECK (method IN ('cash','easypaisa','jazzcash')),
  txn_ref     TEXT,                              -- Easypaisa/JazzCash reference
  paid_at     INTEGER NOT NULL,
  note        TEXT,
  created_at  INTEGER NOT NULL
);
CREATE INDEX idx_pay_cust  ON payments(customer_id, paid_at DESC);
CREATE INDEX idx_pay_order ON payments(order_id);
CREATE INDEX idx_pay_date  ON payments(paid_at);

-- ---------- backup tracking (BAK-02/05) ----------
CREATE TABLE backup_state (
  id               INTEGER PRIMARY KEY CHECK (id = 1),
  last_change_at   INTEGER NOT NULL DEFAULT 0,   -- bumped by triggers on every data write
  last_backup_at   INTEGER NOT NULL DEFAULT 0,   -- last SUCCESSFUL upload
  last_backup_ok   INTEGER NOT NULL DEFAULT 0,
  last_snapshot_id TEXT,
  pending_upload_session TEXT                    -- resumable-upload session (BAK-03)
);
INSERT INTO backup_state(id) VALUES (1);

-- Triggers: any write marks the database "dirty" (cheap single-row update).
CREATE TRIGGER trg_dirty_cust_i AFTER INSERT ON customers BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
CREATE TRIGGER trg_dirty_cust_u AFTER UPDATE ON customers BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
CREATE TRIGGER trg_dirty_meas_i AFTER INSERT ON measurements BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
CREATE TRIGGER trg_dirty_ord_i AFTER INSERT ON orders BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
CREATE TRIGGER trg_dirty_ord_u AFTER UPDATE ON orders BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
CREATE TRIGGER trg_dirty_pay_i AFTER INSERT ON payments BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
CREATE TRIGGER trg_dirty_pay_d AFTER DELETE ON payments BEGIN
  UPDATE backup_state SET last_change_at = (strftime('%s','now')*1000) WHERE id=1; END;
-- (item/person/template/settings changes always accompany one of the above writes, or are
--  covered by the app calling markDirty(); the logic layer does this inside its transaction helper.)

-- ---------- derived views ----------
-- Order balance (non-cancelled orders): total - payments on that order
CREATE VIEW v_order_balance AS
SELECT o.id AS order_id, o.customer_id, o.total,
       COALESCE(SUM(p.amount),0) AS paid,
       o.total - COALESCE(SUM(p.amount),0) AS balance
FROM orders o LEFT JOIN payments p ON p.order_id = o.id
WHERE o.status <> 'cancelled'
GROUP BY o.id;

-- Customer khata balance (Q4/Q5 decision):
--   balance = sum(total of NON-cancelled orders) - sum(ALL payments incl. those on cancelled orders, refunds negative)
--   Negative balance = customer credit (cancelled-order money kept as credit is applied automatically to later orders).
CREATE VIEW v_customer_balance AS
SELECT c.id AS customer_id,
       COALESCE((SELECT SUM(total) FROM orders o WHERE o.customer_id=c.id AND o.status<>'cancelled'),0)
     - COALESCE((SELECT SUM(amount) FROM payments p WHERE p.customer_id=c.id),0) AS balance
FROM customers c;
