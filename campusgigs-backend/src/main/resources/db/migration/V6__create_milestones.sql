CREATE TABLE milestones (
    milestone_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES contracts(contract_id),
    order_index INTEGER NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    amount NUMERIC(15,2) NOT NULL,
    status milestone_status_enum NOT NULL DEFAULT 'PENDING',
    due_date TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ,
    accepted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT milestone_amount_positive CHECK (amount > 0),
    CONSTRAINT unique_order_per_contract UNIQUE (contract_id, order_index)
);

CREATE INDEX idx_milestones_contract_id ON milestones(contract_id);
CREATE INDEX idx_milestones_status ON milestones(status);
