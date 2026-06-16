CREATE TABLE escrow_locks (
    escrow_lock_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL UNIQUE REFERENCES contracts(contract_id),
    wallet_id UUID NOT NULL REFERENCES wallets(wallet_id),
    total_amount NUMERIC(15,2) NOT NULL,
    released_amount NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    status escrow_status_enum NOT NULL DEFAULT 'LOCKED',
    locked_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT total_amount_positive CHECK (total_amount > 0),
    CONSTRAINT released_not_exceed_total CHECK (released_amount <= total_amount)
);
