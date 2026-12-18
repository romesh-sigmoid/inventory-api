CREATE TABLE IF NOT EXISTS items (
  sku         TEXT PRIMARY KEY,
  name        TEXT        NOT NULL,
  quantity    INTEGER     NOT NULL CHECK (quantity >= 0),
  location    TEXT        NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS adjustments (
  id          BIGSERIAL PRIMARY KEY,
  sku         TEXT        NOT NULL REFERENCES items (sku),
  delta       INTEGER     NOT NULL,
  reason      TEXT        NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS adjustments_sku_idx ON adjustments (sku, created_at);
