package com.campusgigs.controller;

import com.campusgigs.domain.User;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.NotificationResponse;
import com.campusgigs.dto.response.UnreadCountResponse;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.JwtTokenProvider;
import com.campusgigs.service.NotificationService;
import com.campusgigs.service.SseEmitterService;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

@RestController
@RequestMapping("/api/v1/notifications")
public class NotificationController {

    private final NotificationService notificationService;
    private final SseEmitterService sseEmitterService;
    private final JwtTokenProvider jwtTokenProvider;
    private final UserRepository userRepository;

    public NotificationController(
            NotificationService notificationService,
            SseEmitterService sseEmitterService,
            JwtTokenProvider jwtTokenProvider,
            UserRepository userRepository) {
        this.notificationService = notificationService;
        this.sseEmitterService = sseEmitterService;
        this.jwtTokenProvider = jwtTokenProvider;
        this.userRepository = userRepository;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<NotificationResponse>>> getNotifications(
            @RequestParam(name = "before", required = false) String before,
            @RequestParam(name = "size", required = false) Integer size) {
        Instant cursor = (before == null || before.isBlank()) ? null : Instant.parse(before);
        List<NotificationResponse> notifications =
                notificationService.getNotifications(cursor, size);
        return ResponseEntity.ok(
                ApiResponse.ok(notifications, "Notifications retrieved"));
    }

    @GetMapping("/unread-count")
    public ResponseEntity<ApiResponse<UnreadCountResponse>> unreadCount() {
        long count = notificationService.unreadCount();
        return ResponseEntity.ok(
                ApiResponse.ok(new UnreadCountResponse(count), "Unread count retrieved"));
    }

    @PutMapping("/{notificationId}/read")
    public ResponseEntity<ApiResponse<Void>> markRead(
            @PathVariable UUID notificationId) {
        notificationService.markRead(notificationId);
        return ResponseEntity.ok(ApiResponse.ok(null, "Notification marked as read"));
    }

    @PutMapping("/read-all")
    public ResponseEntity<ApiResponse<Void>> markAllRead() {
        notificationService.markAllRead();
        return ResponseEntity.ok(ApiResponse.ok(null, "All notifications marked as read"));
    }

    @GetMapping(value = "/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public SseEmitter stream(@RequestParam String token) {
        String jwt = bearerToken(token);
        try {
            jwtTokenProvider.validateToken(jwt);
        } catch (RuntimeException exception) {
            throw new UnauthorizedException("Invalid SSE token");
        }
        String email = jwtTokenProvider.getUsernameFromToken(jwt);
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new UnauthorizedException("Unknown SSE user"));
        return sseEmitterService.createUserEmitter(user.getId());
    }

    private String bearerToken(String token) {
        if (token == null || token.isBlank()) {
            throw new UnauthorizedException("Missing SSE token");
        }
        if (token.startsWith("Bearer ")) {
            return token.substring("Bearer ".length());
        }
        return token;
    }
}
