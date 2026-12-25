package com.campusgigs.controller;

import com.campusgigs.security.ResourceAccessPolicy;
import com.campusgigs.service.SseEmitterService;
import java.util.UUID;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

@RestController
@RequestMapping("/api/v1/tasks")
public class SseController {

    private final SseEmitterService sseEmitterService;
    private final ResourceAccessPolicy authProxy;

    public SseController(
            SseEmitterService sseEmitterService,
            ResourceAccessPolicy authProxy) {
        this.sseEmitterService = sseEmitterService;
        this.authProxy = authProxy;
    }

    @GetMapping(value = "/{taskId}/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    public SseEmitter streamTaskEvents(@PathVariable UUID taskId) {
        return sseEmitterService.createEmitter(taskId, authProxy.currentUserId());
    }
}
