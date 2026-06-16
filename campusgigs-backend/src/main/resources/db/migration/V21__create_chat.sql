CREATE TABLE chat_messages (
    message_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES contracts(contract_id),
    sender_id UUID NOT NULL REFERENCES users(user_id),
    body TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_chat_messages_contract_created
    ON chat_messages(contract_id, created_at DESC);
CREATE INDEX idx_chat_messages_sender_id ON chat_messages(sender_id);

CREATE TABLE chat_attachments (
    attachment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    message_id UUID NOT NULL REFERENCES chat_messages(message_id) ON DELETE CASCADE,
    file_name TEXT NOT NULL,
    content_type TEXT NOT NULL,
    file_size BIGINT NOT NULL,
    data BYTEA NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT chat_attachment_size_positive CHECK (file_size > 0)
);

CREATE INDEX idx_chat_attachments_message_id ON chat_attachments(message_id);

CREATE TABLE chat_reads (
    read_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES contracts(contract_id),
    user_id UUID NOT NULL REFERENCES users(user_id),
    last_read_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT unique_chat_read_per_user_per_contract UNIQUE (contract_id, user_id)
);

CREATE INDEX idx_chat_reads_contract_user ON chat_reads(contract_id, user_id);
