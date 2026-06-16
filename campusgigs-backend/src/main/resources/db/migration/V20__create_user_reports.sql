CREATE TABLE user_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID NOT NULL REFERENCES users(user_id),
    reported_id UUID NOT NULL REFERENCES users(user_id),
    category TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at TIMESTAMPTZ,
    admin_note TEXT,

    CONSTRAINT reporter_not_reported CHECK (reporter_id <> reported_id),
    CONSTRAINT unique_user_report UNIQUE (reporter_id, reported_id)
);

CREATE INDEX idx_user_reports_reported_id ON user_reports(reported_id);
CREATE INDEX idx_user_reports_reporter_id ON user_reports(reporter_id);
