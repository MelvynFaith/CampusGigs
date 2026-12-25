package com.campusgigs.security;

import com.campusgigs.domain.User;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import java.util.List;
import java.util.UUID;
import javax.crypto.SecretKey;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.stereotype.Component;

@Component
public class JwtTokenProvider {

    private static final String TYPE_CLAIM = "type";
    private static final String ACCESS_TYPE = "access";
    private static final String REFRESH_TYPE = "refresh";

    private final SecretKey secretKey;
    private final long accessExpiryMs;
    private final long refreshExpiryMs;

    public JwtTokenProvider(
            @Value("${jwt.secret}") String secret,
            @Value("${jwt.access-expiry-ms}") long accessExpiryMs,
            @Value("${jwt.refresh-expiry-ms}") long refreshExpiryMs) {
        this.secretKey = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.accessExpiryMs = accessExpiryMs;
        this.refreshExpiryMs = refreshExpiryMs;
    }

    public String generateAccessToken(Authentication authentication) {
        List<String> roles = authentication.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .toList();
        return generateToken(authentication.getName(), roles, ACCESS_TYPE, accessExpiryMs);
    }

    public String generateAccessToken(User user) {
        return generateToken(user.getEmail(), roleNames(user), ACCESS_TYPE, accessExpiryMs);
    }

    public String generateRefreshToken(User user) {
        return generateToken(user.getEmail(), roleNames(user), REFRESH_TYPE, refreshExpiryMs);
    }

    /** Throws a JwtException when the token is invalid, expired or a refresh token. */
    public void requireAccessToken(String token) {
        requireType(token, ACCESS_TYPE);
    }

    public void requireRefreshToken(String token) {
        requireType(token, REFRESH_TYPE);
    }

    private void requireType(String token, String type) {
        if (!type.equals(claims(token).get(TYPE_CLAIM, String.class))) {
            throw new JwtException("Expected a token of type " + type);
        }
    }

    public String getUsernameFromToken(String token) {
        return claims(token).getSubject();
    }

    private String generateToken(String subject, List<String> roles, String type, long expiryMs) {
        Instant now = Instant.now();
        return Jwts.builder()
                .id(UUID.randomUUID().toString())
                .subject(subject)
                .claim("roles", roles)
                .claim(TYPE_CLAIM, type)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusMillis(expiryMs)))
                .signWith(secretKey)
                .compact();
    }

    private Claims claims(String token) {
        return Jwts.parser()
                .verifyWith(secretKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    private List<String> roleNames(User user) {
        return user.getRoles().stream()
                .map(role -> role.getName().name())
                .toList();
    }
}
