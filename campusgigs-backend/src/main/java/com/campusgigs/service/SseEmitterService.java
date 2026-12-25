package com.campusgigs.service;

import java.io.IOException;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.function.Predicate;
import org.springframework.stereotype.Service;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

@Service
public class SseEmitterService {

    private static final long EMITTER_TIMEOUT_MS = 180_000L;

    private final ConcurrentHashMap<UUID, CopyOnWriteArrayList<TaskSubscriber>> emitters =
            new ConcurrentHashMap<>();

    private final ConcurrentHashMap<UUID, CopyOnWriteArrayList<SseEmitter>> userEmitters =
            new ConcurrentHashMap<>();

    public SseEmitter createEmitter(UUID taskId, UUID userId) {
        SseEmitter emitter = new SseEmitter(EMITTER_TIMEOUT_MS);
        emitters.computeIfAbsent(taskId, ignored -> new CopyOnWriteArrayList<>())
                .add(new TaskSubscriber(userId, emitter));

        emitter.onCompletion(() -> removeEmitter(taskId, emitter));
        emitter.onTimeout(() -> removeEmitter(taskId, emitter));
        emitter.onError(error -> removeEmitter(taskId, emitter));
        return emitter;
    }

    public SseEmitter createUserEmitter(UUID userId) {
        SseEmitter emitter = new SseEmitter(EMITTER_TIMEOUT_MS);
        userEmitters.computeIfAbsent(userId, ignored -> new CopyOnWriteArrayList<>())
                .add(emitter);

        emitter.onCompletion(() -> removeUserEmitter(userId, emitter));
        emitter.onTimeout(() -> removeUserEmitter(userId, emitter));
        emitter.onError(error -> removeUserEmitter(userId, emitter));
        return emitter;
    }

    public void sendTaskStatusEvent(UUID taskId, Object payload) {
        sendEvent(taskId, "task-status", payload, userId -> true);
    }

    public void sendBidEvent(UUID taskId, Object payload) {
        sendEvent(taskId, "bid-submitted", payload, userId -> true);
    }

    public void sendDisputeEvent(UUID taskId, Set<UUID> recipients, Object payload) {
        sendEvent(taskId, "dispute-raised", payload, recipients::contains);
    }

    public void sendMilestoneEvent(UUID taskId, Set<UUID> recipients, Object payload) {
        sendEvent(taskId, "milestone-accepted", payload, recipients::contains);
    }

    public void sendChatEvent(UUID taskId, Set<UUID> recipients, Object payload) {
        sendEvent(taskId, "chat-message", payload, recipients::contains);
    }

    public void sendNotificationEvent(UUID userId, Object payload) {
        sendUserEvent(userId, "notification", payload);
    }

    void removeEmitter(UUID taskId, SseEmitter emitter) {
        CopyOnWriteArrayList<TaskSubscriber> taskEmitters = emitters.get(taskId);
        if (taskEmitters == null) {
            return;
        }
        taskEmitters.removeIf(subscriber -> subscriber.emitter() == emitter);
        if (taskEmitters.isEmpty()) {
            emitters.remove(taskId, taskEmitters);
        }
    }

    void removeUserEmitter(UUID userId, SseEmitter emitter) {
        CopyOnWriteArrayList<SseEmitter> channel = userEmitters.get(userId);
        if (channel == null) {
            return;
        }
        channel.remove(emitter);
        if (channel.isEmpty()) {
            userEmitters.remove(userId, channel);
        }
    }

    private void sendEvent(
            UUID taskId,
            String eventName,
            Object payload,
            Predicate<UUID> mayReceive) {
        CopyOnWriteArrayList<TaskSubscriber> taskEmitters = emitters.get(taskId);
        if (taskEmitters == null) {
            return;
        }
        for (TaskSubscriber subscriber : taskEmitters) {
            if (!mayReceive.test(subscriber.userId())) {
                continue;
            }
            try {
                subscriber.emitter().send(SseEmitter.event()
                        .name(eventName)
                        .data(payload));
            } catch (IOException | IllegalStateException exception) {
                removeEmitter(taskId, subscriber.emitter());
            }
        }
    }

    private void sendUserEvent(UUID userId, String eventName, Object payload) {
        CopyOnWriteArrayList<SseEmitter> channel = userEmitters.get(userId);
        if (channel == null) {
            return;
        }
        for (SseEmitter emitter : channel) {
            try {
                emitter.send(SseEmitter.event()
                        .name(eventName)
                        .data(payload));
            } catch (IOException | IllegalStateException exception) {
                removeUserEmitter(userId, emitter);
            }
        }
    }

    private record TaskSubscriber(UUID userId, SseEmitter emitter) {
    }
}
