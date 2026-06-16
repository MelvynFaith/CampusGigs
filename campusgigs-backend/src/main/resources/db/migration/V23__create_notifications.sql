CREATE TABLE notifications (
    notification_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_id UUID NOT NULL REFERENCES users(user_id),
    type TEXT NOT NULL,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    reference_type TEXT,
    reference_id UUID,
    task_id UUID,
    collapse_key TEXT,
    is_read BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_notifications_recipient_created
    ON notifications(recipient_id, created_at DESC);
CREATE INDEX idx_notifications_recipient_unread
    ON notifications(recipient_id) WHERE is_read = false;
CREATE UNIQUE INDEX uq_notifications_collapse
    ON notifications(recipient_id, collapse_key) WHERE collapse_key IS NOT NULL;
