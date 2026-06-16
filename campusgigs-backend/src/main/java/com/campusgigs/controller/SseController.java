package com.campusgigs.controller;

import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.security.JwtTokenProvider;
import com.campusgigs.service.SseEmitterService;
import java.util.UUID;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

@RestController
@RequestMapping("/api/v1/tasks")
public class SseController {

    private final SseEmitterService sseEmitterService;
    private final JwtTokenProvider jwtTokenProvider;

    public SseController(
            SseEmitterService sseEmitterService,
            JwtTokenProvider jwtTokenProvider) {
        this.sseEmitterService = sseEmitterService;
        this.jwtTokenProvider = jwtTokenProvider;
    }

    @GetMapping(value = "/{taskId}/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public SseEmitter streamTaskEvents(
            @PathVariable UUID taskId,
            @RequestParam String token) {
        String jwt = bearerToken(token);
        try {
            jwtTokenProvider.validateToken(jwt);
        } catch (RuntimeException exception) {
            throw new UnauthorizedException("Invalid SSE token");
        }
        return sseEmitterService.createEmitter(taskId);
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
