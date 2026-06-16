CREATE TABLE tasks (
    task_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_id UUID NOT NULL REFERENCES users(user_id),
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    category VARCHAR(100) NOT NULL,
    skill_tags TEXT[],
    budget_min NUMERIC(15,2) NOT NULL,
    budget_max NUMERIC(15,2) NOT NULL,
    deadline TIMESTAMPTZ NOT NULL,
    max_revisions INTEGER NOT NULL DEFAULT 2,
    is_milestone_based BOOLEAN NOT NULL DEFAULT FALSE,
    milestone_templates JSONB,
    attachment_urls TEXT[],
    status task_status_enum NOT NULL DEFAULT 'OPEN',
    ranking_strategy ranking_strategy_enum NOT NULL DEFAULT 'SCORE_WEIGHTED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT budget_range_valid CHECK (budget_max >= budget_min),
    CONSTRAINT max_revisions_non_negative CHECK (max_revisions >= 0)
);

CREATE INDEX idx_tasks_status ON tasks(status);
CREATE INDEX idx_tasks_client_id ON tasks(client_id);
CREATE INDEX idx_tasks_category ON tasks(category);
