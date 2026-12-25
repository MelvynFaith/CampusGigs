package com.campusgigs.service;

import com.campusgigs.domain.RefreshToken;
import com.campusgigs.domain.Role;
import com.campusgigs.domain.User;
import com.campusgigs.domain.Wallet;
import com.campusgigs.domain.enums.RoleName;
import com.campusgigs.dto.request.LoginRequest;
import com.campusgigs.dto.request.RegisterRequest;
import com.campusgigs.dto.response.TokenResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.repository.RefreshTokenRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.repository.WalletRepository;
import com.campusgigs.security.JwtTokenProvider;
import io.jsonwebtoken.JwtException;
import jakarta.persistence.EntityManager;
import java.time.Instant;
import java.util.EnumMap;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

    private static final String TOKEN_TYPE = "Bearer";
    private static final Map<RoleName, UUID> SEEDED_ROLE_IDS = seededRoleIds();

    private final UserRepository userRepository;
    private final WalletRepository walletRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider tokenProvider;
    private final EntityManager entityManager;
    private final long accessExpiryMs;
    private final long refreshExpiryMs;
    private final String unknownUserHash;

    public AuthService(
            UserRepository userRepository,
            WalletRepository walletRepository,
            RefreshTokenRepository refreshTokenRepository,
            PasswordEncoder passwordEncoder,
            JwtTokenProvider tokenProvider,
            EntityManager entityManager,
            @Value("${jwt.access-expiry-ms}") long accessExpiryMs,
            @Value("${jwt.refresh-expiry-ms}") long refreshExpiryMs) {
        this.userRepository = userRepository;
        this.walletRepository = walletRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.passwordEncoder = passwordEncoder;
        this.tokenProvider = tokenProvider;
        this.entityManager = entityManager;
        this.accessExpiryMs = accessExpiryMs;
        this.refreshExpiryMs = refreshExpiryMs;
        this.unknownUserHash = passwordEncoder.encode(UUID.randomUUID().toString());
    }

    @Transactional
    public TokenResponse register(RegisterRequest request) {
        String email = normalizeEmail(request.email());
        if (userRepository.existsByEmail(email)) {
            throw new InvalidStateTransitionException("Email already in use");
        }
        if (userRepository.existsByUsername(request.username())) {
            throw new InvalidStateTransitionException("Username already in use");
        }

        User user = new User();
        user.setUsername(request.username());
        user.setEmail(email);
        user.setPasswordHash(passwordEncoder.encode(request.password()));
        user.setFullName(request.fullName());
        user.setBio(request.bio());
        user.setRoles(resolveAllowedRoles(request.roles()));

        User savedUser = userRepository.save(user);

        Wallet wallet = new Wallet();
        wallet.setUser(savedUser);
        walletRepository.save(wallet);

        return issueTokenPair(savedUser);
    }

    @Transactional
    public TokenResponse login(LoginRequest request) {
        User user = userRepository.findByEmail(normalizeEmail(request.email())).orElse(null);
        // Always hash, so response time does not reveal which emails exist.
        String hash = user == null ? unknownUserHash : user.getPasswordHash();
        if (!passwordEncoder.matches(request.password(), hash) || user == null) {
            throw new UnauthorizedException("Invalid credentials");
        }
        return issueTokenPair(user);
    }

    @Transactional
    public TokenResponse refreshToken(String refreshToken) {
        RefreshToken storedToken = refreshTokenRepository.findByToken(refreshToken)
                .orElseThrow(() -> new UnauthorizedException("Invalid refresh token"));
        if (storedToken.isRevoked()
                || storedToken.isExpired()
                || !isValid(refreshToken)) {
            throw new UnauthorizedException("Refresh token expired or revoked");
        }

        User user = userRepository.findById(storedToken.getUserId())
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        storedToken.setRevoked(true);
        refreshTokenRepository.save(storedToken);

        return issueTokenPair(user);
    }

    @Transactional
    public void logout(String refreshToken) {
        RefreshToken storedToken = refreshTokenRepository.findByToken(refreshToken)
                .orElseThrow(() -> new UnauthorizedException("Invalid refresh token"));
        storedToken.setRevoked(true);
        refreshTokenRepository.save(storedToken);
    }

    private String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    private boolean isValid(String token) {
        try {
            tokenProvider.requireRefreshToken(token);
            return true;
        } catch (JwtException exception) {
            return false;
        }
    }

    private TokenResponse issueTokenPair(User user) {
        if (!user.isActive()) {
            throw new UnauthorizedException("User account is deactivated");
        }
        String accessToken = tokenProvider.generateAccessToken(user);
        String refreshToken = tokenProvider.generateRefreshToken(user);

        RefreshToken storedToken = new RefreshToken();
        storedToken.setUserId(user.getId());
        storedToken.setToken(refreshToken);
        storedToken.setExpiresAt(Instant.now().plusMillis(refreshExpiryMs));
        refreshTokenRepository.save(storedToken);

        return new TokenResponse(
                accessToken,
                refreshToken,
                TOKEN_TYPE,
                accessExpiryMs / 1000);
    }

    private Set<Role> resolveAllowedRoles(Set<RoleName> requestedRoles) {
        return requestedRoles.stream()
                .map(this::requireClientOrFreelancer)
                .map(this::roleReference)
                .collect(Collectors.toSet());
    }

    private RoleName requireClientOrFreelancer(RoleName roleName) {
        if (roleName == RoleName.ROLE_ADMIN) {
            throw new InvalidStateTransitionException("ROLE_ADMIN cannot self-register");
        }
        return roleName;
    }

    private Role roleReference(RoleName roleName) {
        UUID roleId = SEEDED_ROLE_IDS.get(roleName);
        if (roleId == null) {
            throw new InvalidStateTransitionException("Unsupported role: " + roleName);
        }
        return entityManager.getReference(Role.class, roleId);
    }

    private static Map<RoleName, UUID> seededRoleIds() {
        Map<RoleName, UUID> roleIds = new EnumMap<>(RoleName.class);
        roleIds.put(
                RoleName.ROLE_CLIENT,
                UUID.fromString("00000000-0000-0000-0000-000000000001"));
        roleIds.put(
                RoleName.ROLE_FREELANCER,
                UUID.fromString("00000000-0000-0000-0000-000000000002"));
        roleIds.put(
                RoleName.ROLE_ADMIN,
                UUID.fromString("00000000-0000-0000-0000-000000000003"));
        return Map.copyOf(roleIds);
    }
}
