ALTER TABLE tasks ALTER COLUMN ranking_strategy TYPE text USING ranking_strategy::text;
ALTER TABLE tasks ALTER COLUMN status TYPE text USING status::text;
ALTER TABLE contracts ALTER COLUMN status TYPE text USING status::text;
ALTER TABLE bids ALTER COLUMN status TYPE text USING status::text;
ALTER TABLE milestones ALTER COLUMN status TYPE text USING status::text;
ALTER TABLE disputes ALTER COLUMN status TYPE text USING status::text;
ALTER TABLE escrow_locks ALTER COLUMN status TYPE text USING status::text;
ALTER TABLE roles ALTER COLUMN name TYPE text USING name::text;