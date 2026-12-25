-- Mel@x.com and mel@x.com are the same mailbox. New rows are stored lowercased by
-- the application; the index guards against anything that bypasses it.
UPDATE users SET email = lower(email) WHERE email <> lower(email);

CREATE UNIQUE INDEX uq_users_email_lower ON users (lower(email));
