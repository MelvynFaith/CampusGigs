package com.campusgigs.config;

import com.campusgigs.domain.Role;
import com.campusgigs.domain.User;
import com.campusgigs.domain.Wallet;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.repository.WalletRepository;
import jakarta.persistence.EntityManager;
import java.util.Set;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Creates the first administrator from ADMIN_EMAIL and ADMIN_PASSWORD, so no
 * credentials ever live in a migration. Does nothing when they are unset or the
 * account already exists.
 */
@Component
public class AdminBootstrap implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(AdminBootstrap.class);
    private static final UUID ADMIN_ROLE_ID =
            UUID.fromString("00000000-0000-0000-0000-000000000003");
    private static final int MIN_PASSWORD_LENGTH = 12;

    private final UserRepository userRepository;
    private final WalletRepository walletRepository;
    private final PasswordEncoder passwordEncoder;
    private final EntityManager entityManager;
    private final String email;
    private final String password;

    public AdminBootstrap(
            UserRepository userRepository,
            WalletRepository walletRepository,
            PasswordEncoder passwordEncoder,
            EntityManager entityManager,
            @Value("${admin.email:}") String email,
            @Value("${admin.password:}") String password) {
        this.userRepository = userRepository;
        this.walletRepository = walletRepository;
        this.passwordEncoder = passwordEncoder;
        this.entityManager = entityManager;
        this.email = email.trim().toLowerCase();
        this.password = password;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        if (email.isEmpty() || password.isEmpty() || userRepository.existsByEmail(email)) {
            return;
        }
        if (password.length() < MIN_PASSWORD_LENGTH) {
            throw new IllegalStateException(
                    "ADMIN_PASSWORD must be at least " + MIN_PASSWORD_LENGTH + " characters");
        }
        User admin = new User();
        admin.setUsername("admin");
        admin.setEmail(email);
        admin.setPasswordHash(passwordEncoder.encode(password));
        admin.setFullName("Administrator");
        admin.setRoles(Set.of(entityManager.getReference(Role.class, ADMIN_ROLE_ID)));
        User saved = userRepository.save(admin);

        Wallet wallet = new Wallet();
        wallet.setUser(saved);
        walletRepository.save(wallet);
        log.info("Created the initial administrator account");
    }
}
