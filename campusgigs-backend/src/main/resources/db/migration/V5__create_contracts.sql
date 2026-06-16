CREATE TABLE contracts (
    contract_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL UNIQUE REFERENCES tasks(task_id),
    client_id UUID NOT NULL REFERENCES users(user_id),
    freelancer_id UUID NOT NULL REFERENCES users(user_id),
    accepted_bid_id UUID NOT NULL UNIQUE REFERENCES bids(bid_id),
    agreed_amount NUMERIC(15,2) NOT NULL,
    deadline TIMESTAMPTZ NOT NULL,
    remaining_revisions INTEGER NOT NULL,
    is_milestone_based BOOLEAN NOT NULL DEFAULT FALSE,
    status task_status_enum NOT NULL DEFAULT 'IN_PROGRESS',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT remaining_revisions_non_negative CHECK (remaining_revisions >= 0),
    CONSTRAINT agreed_amount_positive CHECK (agreed_amount > 0)
);

CREATE INDEX idx_contracts_task_id ON contracts(task_id);
CREATE INDEX idx_contracts_client_id ON contracts(client_id);
CREATE INDEX idx_contracts_freelancer_id ON contracts(freelancer_id);
CREATE INDEX idx_contracts_status ON contracts(status);
