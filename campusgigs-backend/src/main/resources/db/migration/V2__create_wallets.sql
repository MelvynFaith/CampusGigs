CREATE TABLE wallets (
    wallet_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES users(user_id),
    balance NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    locked_balance NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT balance_non_negative CHECK (balance >= 0),
    CONSTRAINT locked_balance_non_negative CHECK (locked_balance >= 0)
);
