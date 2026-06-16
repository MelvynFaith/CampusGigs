INSERT INTO roles (role_id, name) VALUES
    ('00000000-0000-0000-0000-000000000001', 'ROLE_CLIENT'),
    ('00000000-0000-0000-0000-000000000002', 'ROLE_FREELANCER'),
    ('00000000-0000-0000-0000-000000000003', 'ROLE_ADMIN');

INSERT INTO users (
    user_id, username, email, password_hash, full_name
) VALUES (
    '00000000-0000-0000-0000-000000000000',
    'system',
    'system@campusgigs.internal',
    '$2a$10$xOSEBjPE7MLXqR3X.jMvz.eBxHfPHa1LMDLEBzTw4lNL2xWXjbOVi',
    'System'
);

INSERT INTO wallets (wallet_id, user_id) VALUES (
    '00000000-0000-0000-0000-000000000010',
    '00000000-0000-0000-0000-000000000000'
);

INSERT INTO user_roles (user_id, role_id) VALUES (
    '00000000-0000-0000-0000-000000000000',
    '00000000-0000-0000-0000-000000000003'
);

INSERT INTO users (user_id, username, email, password_hash, full_name) VALUES
    (
        '00000000-0000-0000-0001-000000000001',
        'test_client_1',
        'client1@test.com',
        '$2a$10$xOSEBjPE7MLXqR3X.jMvz.eBxHfPHa1LMDLEBzTw4lNL2xWXjbOVi',
        'Test Client One'
    ),
    (
        '00000000-0000-0000-0001-000000000002',
        'test_client_2',
        'client2@test.com',
        '$2a$10$xOSEBjPE7MLXqR3X.jMvz.eBxHfPHa1LMDLEBzTw4lNL2xWXjbOVi',
        'Test Client Two'
    ),
    (
        '00000000-0000-0000-0002-000000000001',
        'test_freelancer_1',
        'freelancer1@test.com',
        '$2a$10$xOSEBjPE7MLXqR3X.jMvz.eBxHfPHa1LMDLEBzTw4lNL2xWXjbOVi',
        'Test Freelancer One'
    ),
    (
        '00000000-0000-0000-0002-000000000002',
        'test_freelancer_2',
        'freelancer2@test.com',
        '$2a$10$xOSEBjPE7MLXqR3X.jMvz.eBxHfPHa1LMDLEBzTw4lNL2xWXjbOVi',
        'Test Freelancer Two'
    );

INSERT INTO user_roles (user_id, role_id) VALUES
    (
        '00000000-0000-0000-0001-000000000001',
        '00000000-0000-0000-0000-000000000001'
    ),
    (
        '00000000-0000-0000-0001-000000000002',
        '00000000-0000-0000-0000-000000000001'
    ),
    (
        '00000000-0000-0000-0002-000000000001',
        '00000000-0000-0000-0000-000000000002'
    ),
    (
        '00000000-0000-0000-0002-000000000002',
        '00000000-0000-0000-0000-000000000002'
    );

INSERT INTO wallets (wallet_id, user_id, balance) VALUES
    (
        '00000000-0000-0000-0001-000000000010',
        '00000000-0000-0000-0001-000000000001',
        5000000.00
    ),
    (
        '00000000-0000-0000-0001-000000000020',
        '00000000-0000-0000-0001-000000000002',
        5000000.00
    ),
    (
        '00000000-0000-0000-0002-000000000010',
        '00000000-0000-0000-0002-000000000001',
        0.00
    ),
    (
        '00000000-0000-0000-0002-000000000020',
        '00000000-0000-0000-0002-000000000002',
        0.00
    );
