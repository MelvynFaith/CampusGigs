-- V13/V14 seeded an administrator and four demo accounts whose password is
-- public. The system user must stay (auto-raised disputes reference it) but it
-- can no longer log in or act as an administrator.
UPDATE users
SET password_hash = '!', is_active = FALSE
WHERE user_id = '00000000-0000-0000-0000-000000000000';

DELETE FROM user_roles
WHERE user_id = '00000000-0000-0000-0000-000000000000';

DELETE FROM refresh_tokens
WHERE user_id IN (
    '00000000-0000-0000-0000-000000000000',
    '00000000-0000-0000-0001-000000000001',
    '00000000-0000-0000-0001-000000000002',
    '00000000-0000-0000-0002-000000000001',
    '00000000-0000-0000-0002-000000000002'
);

-- Delete the demo accounts. An account that is already referenced by real rows
-- is locked instead, so history is preserved.
DO $$
DECLARE
    demo_id UUID;
BEGIN
    FOREACH demo_id IN ARRAY ARRAY[
        '00000000-0000-0000-0001-000000000001',
        '00000000-0000-0000-0001-000000000002',
        '00000000-0000-0000-0002-000000000001',
        '00000000-0000-0000-0002-000000000002'
    ]::UUID[] LOOP
        BEGIN
            DELETE FROM wallets WHERE user_id = demo_id;
            DELETE FROM users WHERE user_id = demo_id;
        EXCEPTION WHEN foreign_key_violation THEN
            UPDATE users
            SET password_hash = '!', is_active = FALSE
            WHERE user_id = demo_id;
        END;
    END LOOP;
END $$;
