CREATE TABLE bids (
    bid_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL REFERENCES tasks(task_id),
    freelancer_id UUID NOT NULL REFERENCES users(user_id),
    amount NUMERIC(15,2) NOT NULL,
    proposal TEXT NOT NULL,
    estimated_days INTEGER NOT NULL,
    status bid_status_enum NOT NULL DEFAULT 'SUBMITTED',
    bid_score NUMERIC(6,5) NOT NULL DEFAULT 0.00000,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT amount_positive CHECK (amount > 0),
    CONSTRAINT estimated_days_positive CHECK (estimated_days > 0),
    CONSTRAINT unique_bid_per_freelancer UNIQUE (task_id, freelancer_id)
);

CREATE INDEX idx_bids_task_id ON bids(task_id);
CREATE INDEX idx_bids_freelancer_id ON bids(freelancer_id);
CREATE INDEX idx_bids_status ON bids(status);
