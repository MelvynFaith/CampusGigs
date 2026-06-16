UPDATE users 
SET password_hash = '$2a$10$JETKflDJ4M7rz3RJtPGCguEdsqv0TtQJItAXsagPDhyv9uk/cFdv2'
WHERE email IN (
    'client1@test.com',
    'client2@test.com',
    'freelancer1@test.com',
    'freelancer2@test.com',
    'system@campusgigs.internal'
);
