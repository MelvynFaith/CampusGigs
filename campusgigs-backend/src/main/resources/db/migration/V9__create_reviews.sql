CREATE TABLE reviews (
    review_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES contracts(contract_id),
    reviewer_user_id UUID NOT NULL REFERENCES users(user_id),
    reviewed_user_id UUID NOT NULL REFERENCES users(user_id),
    rating SMALLINT NOT NULL,
    comment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT rating_range CHECK (rating >= 1 AND rating <= 5),
    CONSTRAINT unique_review_per_user_per_contract UNIQUE (contract_id, reviewer_user_id),
    CONSTRAINT reviewer_not_reviewed CHECK (reviewer_user_id != reviewed_user_id)
);

CREATE INDEX idx_reviews_reviewed_user_id ON reviews(reviewed_user_id);
CREATE INDEX idx_reviews_contract_id ON reviews(contract_id);
