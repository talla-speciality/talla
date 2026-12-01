CREATE TABLE IF NOT EXISTS voucher_redemptions (
    code TEXT NOT NULL REFERENCES vouchers(code) ON DELETE CASCADE,
    email TEXT NOT NULL REFERENCES accounts(email) ON DELETE CASCADE,
    redeemed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (code, email)
);

CREATE INDEX IF NOT EXISTS voucher_redemptions_email_idx
    ON voucher_redemptions (email, redeemed_at DESC);
