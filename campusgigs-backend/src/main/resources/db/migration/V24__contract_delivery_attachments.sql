-- Proof-of-work delivery: real uploaded files (bytea) attached to a contract
-- delivery, mirroring dispute evidence / chat attachments. Replaces the old
-- URL-only proof. Also persists optional delivery notes on the contract.
ALTER TABLE contracts ADD COLUMN delivery_notes TEXT;

CREATE TABLE contract_delivery_attachments (
    attachment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES contracts(contract_id) ON DELETE CASCADE,
    file_name TEXT NOT NULL,
    content_type TEXT NOT NULL,
    file_size BIGINT NOT NULL,
    data BYTEA NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT contract_delivery_attachment_size_positive CHECK (file_size > 0)
);

CREATE INDEX idx_contract_delivery_attachments_contract_id
    ON contract_delivery_attachments(contract_id);
