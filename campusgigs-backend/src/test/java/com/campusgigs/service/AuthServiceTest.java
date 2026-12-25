package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.RefreshToken;
import com.campusgigs.domain.Role;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.RoleName;
import com.campusgigs.dto.request.LoginRequest;
import com.campusgigs.dto.request.RegisterRequest;
import com.campusgigs.dto.response.TokenResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.repository.RefreshTokenRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.repository.WalletRepository;
import com.campusgigs.security.JwtTokenProvider;
import jakarta.persistence.EntityManager;
import java.time.Instant;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private WalletRepository walletRepository;

    @Mock
    private RefreshTokenRepository refreshTokenRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private JwtTokenProvider tokenProvider;

    @Mock
    private EntityManager entityManager;

    @InjectMocks
    private AuthService authService = new AuthService(null, null, null, null, null, null, 0, 0);

    @BeforeEach
    void setUp() {
        authService = new AuthService(
                userRepository,
                walletRepository,
                refreshTokenRepository,
                passwordEncoder,
                tokenProvider,
                entityManager,
                900000L,
                604800000L);
    }

    @Test
    void register_whenValidRequest_thenCreatesUserWalletAndTokens() {
        Role clientRole = new Role();
        clientRole.setName(RoleName.ROLE_CLIENT);
        when(entityManager.getReference(Role.class, UUID.fromString("00000000-0000-0000-0000-000000000001")))
                .thenReturn(clientRole);
        when(passwordEncoder.encode("password123")).thenReturn("encoded");
        when(userRepository.save(any(User.class))).thenAnswer(invocation -> {
            User user = invocation.getArgument(0);
            user.setId(UUID.randomUUID());
            return user;
        });
        when(tokenProvider.generateAccessToken(any(User.class))).thenReturn("access");
        when(tokenProvider.generateRefreshToken(any(User.class))).thenReturn("refresh");

        TokenResponse response = authService.register(new RegisterRequest(
                "mel", "mel@example.com", "password123", "Mel Vyn", "bio", Set.of(RoleName.ROLE_CLIENT)));

        assertThat(response.accessToken()).isEqualTo("access");
        assertThat(response.refreshToken()).isEqualTo("refresh");
        verify(walletRepository).save(any());
        verify(refreshTokenRepository).save(any(RefreshToken.class));
    }

    @Test
    void register_whenEmailExists_thenThrowsException() {
        when(userRepository.existsByEmail("mel@example.com")).thenReturn(true);

        assertThatThrownBy(() -> authService.register(new RegisterRequest(
                "mel", "mel@example.com", "password123", "Mel Vyn", null, Set.of(RoleName.ROLE_CLIENT))))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void login_whenCredentialsValid_thenIssuesTokenPair() {
        User user = user(UUID.randomUUID());
        user.setPasswordHash("encoded");
        when(userRepository.findByEmail("mel@example.com")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("password123", "encoded")).thenReturn(true);
        when(tokenProvider.generateAccessToken(user)).thenReturn("access");
        when(tokenProvider.generateRefreshToken(user)).thenReturn("refresh");

        TokenResponse response = authService.login(new LoginRequest("mel@example.com", "password123"));

        assertThat(response.tokenType()).isEqualTo("Bearer");
        assertThat(response.accessToken()).isEqualTo("access");
    }

    @Test
    void login_whenPasswordInvalid_thenThrowsException() {
        User user = user(UUID.randomUUID());
        user.setPasswordHash("encoded");
        when(userRepository.findByEmail("mel@example.com")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("wrong", "encoded")).thenReturn(false);

        assertThatThrownBy(() -> authService.login(new LoginRequest("mel@example.com", "wrong")))
                .isInstanceOf(UnauthorizedException.class);
    }

    @Test
    void refreshToken_whenTokenValid_thenRevokesOldAndIssuesNewPair() {
        UUID userId = UUID.randomUUID();
        RefreshToken stored = new RefreshToken();
        stored.setUserId(userId);
        stored.setToken("refresh");
        stored.setExpiresAt(Instant.now().plusSeconds(60));
        User user = user(userId);
        when(tokenProvider.validateToken("refresh")).thenReturn(true);
        when(refreshTokenRepository.findByToken("refresh")).thenReturn(Optional.of(stored));
        when(userRepository.findById(userId)).thenReturn(Optional.of(user));
        when(tokenProvider.generateAccessToken(user)).thenReturn("new-access");
        when(tokenProvider.generateRefreshToken(user)).thenReturn("new-refresh");

        TokenResponse response = authService.refreshToken("refresh");

        assertThat(stored.isRevoked()).isTrue();
        assertThat(response.refreshToken()).isEqualTo("new-refresh");
        verify(tokenProvider).validateToken("refresh");
    }

    @Test
    void refreshToken_whenRevoked_thenThrowsException() {
        RefreshToken stored = new RefreshToken();
        stored.setUserId(UUID.randomUUID());
        stored.setToken("refresh");
        stored.setExpiresAt(Instant.now().plusSeconds(60));
        stored.setRevoked(true);
        when(refreshTokenRepository.findByToken("refresh")).thenReturn(Optional.of(stored));

        assertThatThrownBy(() -> authService.refreshToken("refresh"))
                .isInstanceOf(UnauthorizedException.class);
    }

    @Test
    void logout_whenTokenExists_thenRevokesToken() {
        RefreshToken stored = new RefreshToken();
        stored.setExpiresAt(Instant.now().plusSeconds(60));
        when(refreshTokenRepository.findByToken("refresh")).thenReturn(Optional.of(stored));

        authService.logout("refresh");

        assertThat(stored.isRevoked()).isTrue();
        verify(refreshTokenRepository).save(stored);
    }

    @Test
    void logout_whenTokenMissing_thenThrowsException() {
        when(refreshTokenRepository.findByToken("missing")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> authService.logout("missing"))
                .isInstanceOf(UnauthorizedException.class);
    }

    private User user(UUID id) {
        User user = new User();
        user.setId(id);
        user.setUsername("mel");
        user.setEmail("mel@example.com");
        user.setFullName("Mel Vyn");
        return user;
    }
}
