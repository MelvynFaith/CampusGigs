package com.campusgigs.controller;

import com.campusgigs.dto.request.LoginRequest;
import com.campusgigs.dto.request.RegisterRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.TokenResponse;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.security.LoginAttemptLimiter;
import com.campusgigs.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final AuthService authService;
    private final LoginAttemptLimiter loginAttemptLimiter;

    public AuthController(AuthService authService, LoginAttemptLimiter loginAttemptLimiter) {
        this.authService = authService;
        this.loginAttemptLimiter = loginAttemptLimiter;
    }

    @PostMapping("/register")
    public ResponseEntity<ApiResponse<TokenResponse>> register(
            @Valid @RequestBody RegisterRequest request) {
        TokenResponse tokenResponse = authService.register(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(tokenResponse, "User registered successfully"));
    }

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<TokenResponse>> login(
            @Valid @RequestBody LoginRequest request,
            HttpServletRequest httpRequest) {
        String address = httpRequest.getRemoteAddr();
        loginAttemptLimiter.requireAllowed(request.email(), address);
        try {
            TokenResponse tokenResponse = authService.login(request);
            loginAttemptLimiter.recordSuccess(request.email(), address);
            return ResponseEntity.ok(ApiResponse.ok(tokenResponse, "Login successful"));
        } catch (UnauthorizedException exception) {
            loginAttemptLimiter.recordFailure(request.email(), address);
            throw exception;
        }
    }

    @PostMapping("/refresh")
    public ResponseEntity<ApiResponse<TokenResponse>> refresh(
            @Valid @RequestBody RefreshTokenRequest request) {
        TokenResponse tokenResponse = authService.refreshToken(request.refreshToken());
        return ResponseEntity.ok(ApiResponse.ok(tokenResponse, "Token refreshed"));
    }

    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout(
            @Valid @RequestBody RefreshTokenRequest request) {
        authService.logout(request.refreshToken());
        return ResponseEntity.ok(ApiResponse.ok(null, "Logout successful"));
    }

    public record RefreshTokenRequest(@NotBlank String refreshToken) {
    }
}
