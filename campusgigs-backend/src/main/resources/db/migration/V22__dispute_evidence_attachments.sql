-- Replace plain attachment URLs on evidence with real uploaded files (bytea),
-- mirroring chat attachments.
ALTER TABLE dispute_evidence DROP COLUMN attachment_urls;

CREATE TABLE dispute_evidence_attachments (
    attachment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    evidence_id UUID NOT NULL REFERENCES dispute_evidence(evidence_id) ON DELETE CASCADE,
    file_name TEXT NOT NULL,
    content_type TEXT NOT NULL,
    file_size BIGINT NOT NULL,
    data BYTEA NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT dispute_evidence_attachment_size_positive CHECK (file_size > 0)
);

CREATE INDEX idx_dispute_evidence_attachments_evidence_id
    ON dispute_evidence_attachments(evidence_id);
