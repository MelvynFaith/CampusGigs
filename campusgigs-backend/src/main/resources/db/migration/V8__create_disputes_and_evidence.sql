CREATE TABLE disputes (
    dispute_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES contracts(contract_id),
    raised_by_user_id UUID NOT NULL REFERENCES users(user_id),
    assigned_admin_id UUID REFERENCES users(user_id),
    reason TEXT NOT NULL,
    status dispute_status_enum NOT NULL DEFAULT 'RAISED',
    admin_notes TEXT,
    freelancer_settlement_amount NUMERIC(15,2),
    evidence_deadline TIMESTAMPTZ,
    resolved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_disputes_contract_id ON disputes(contract_id);
CREATE INDEX idx_disputes_status ON disputes(status);
CREATE INDEX idx_disputes_admin_id ON disputes(assigned_admin_id);

CREATE TABLE dispute_evidence (
    evidence_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    dispute_id UUID NOT NULL REFERENCES disputes(dispute_id),
    submitted_by_user_id UUID NOT NULL REFERENCES users(user_id),
    description TEXT NOT NULL,
    attachment_urls TEXT[],
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_evidence_dispute_id ON dispute_evidence(dispute_id);
