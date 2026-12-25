-- Demo accounts for local development and tests only. This folder is on the
-- Flyway path in the "dev" and "test" profiles and never in production.
-- Password for every account: TestPass123
INSERT INTO users (user_id, username, email, password_hash, full_name)
SELECT demo.id::UUID, demo.username, demo.email,
       '$2a$10$JETKflDJ4M7rz3RJtPGCguEdsqv0TtQJItAXsagPDhyv9uk/cFdv2',
       demo.full_name
FROM (VALUES
    ('00000000-0000-0000-0001-000000000001', 'test_client_1', 'client1@test.com', 'Test Client One'),
    ('00000000-0000-0000-0001-000000000002', 'test_client_2', 'client2@test.com', 'Test Client Two'),
    ('00000000-0000-0000-0002-000000000001', 'test_freelancer_1', 'freelancer1@test.com', 'Test Freelancer One'),
    ('00000000-0000-0000-0002-000000000002', 'test_freelancer_2', 'freelancer2@test.com', 'Test Freelancer Two'),
    ('00000000-0000-0000-0003-000000000001', 'test_admin', 'admin@test.com', 'Test Admin')
) AS demo(id, username, email, full_name)
ON CONFLICT (user_id) DO UPDATE
SET password_hash = EXCLUDED.password_hash, is_active = TRUE;

INSERT INTO user_roles (user_id, role_id) VALUES
    ('00000000-0000-0000-0001-000000000001', '00000000-0000-0000-0000-000000000001'),
    ('00000000-0000-0000-0001-000000000002', '00000000-0000-0000-0000-000000000001'),
    ('00000000-0000-0000-0002-000000000001', '00000000-0000-0000-0000-000000000002'),
    ('00000000-0000-0000-0002-000000000002', '00000000-0000-0000-0000-000000000002'),
    ('00000000-0000-0000-0003-000000000001', '00000000-0000-0000-0000-000000000003')
ON CONFLICT DO NOTHING;

INSERT INTO wallets (user_id, balance) VALUES
    ('00000000-0000-0000-0001-000000000001', 5000000.00),
    ('00000000-0000-0000-0001-000000000002', 5000000.00),
    ('00000000-0000-0000-0002-000000000001', 0.00),
    ('00000000-0000-0000-0002-000000000002', 0.00),
    ('00000000-0000-0000-0003-000000000001', 0.00)
ON CONFLICT (user_id) DO NOTHING;
