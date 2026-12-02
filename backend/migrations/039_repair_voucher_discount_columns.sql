-- Repair databases where migration 037 was recorded as applied before the
-- voucher discount columns were created (for example after a partial deploy).
-- Keep this migration additive so it is safe on both old and current schemas.
ALTER TABLE vouchers
    ADD COLUMN IF NOT EXISTS discount_type TEXT,
    ADD COLUMN IF NOT EXISTS discount_value NUMERIC,
    ADD COLUMN IF NOT EXISTS product_selectors JSONB NOT NULL DEFAULT '[]'::jsonb;
