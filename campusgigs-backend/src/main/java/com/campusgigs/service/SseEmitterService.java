package com.campusgigs.service;

import java.io.IOException;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.function.Predicate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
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
        emitter.onTimeout(emitter::complete);
        emitter.onError(error -> removeEmitter(taskId, emitter));
        confirmOpen(emitter);
        return emitter;
    }

    public SseEmitter createUserEmitter(UUID userId) {
        SseEmitter emitter = new SseEmitter(EMITTER_TIMEOUT_MS);
        userEmitters.computeIfAbsent(userId, ignored -> new CopyOnWriteArrayList<>())
                .add(emitter);

        emitter.onCompletion(() -> removeUserEmitter(userId, emitter));
        emitter.onTimeout(emitter::complete);
        emitter.onError(error -> removeUserEmitter(userId, emitter));
        confirmOpen(emitter);
        return emitter;
    }

    /** Sends the response headers now, not with the first event. */
    private void confirmOpen(SseEmitter emitter) {
        try {
            emitter.send(SseEmitter.event().comment("connected"));
        } catch (IOException exception) {
            emitter.completeWithError(exception);
        }
    }

    public void sendTaskStatusEvent(UUID taskId, Object payload) {
        sendEvent(taskId, "task-status", payload, userId -> true);
    }

    public void sendBidEvent(UUID taskId, UUID taskOwnerId, Object payload) {
        sendEvent(taskId, "bid-submitted", payload, taskOwnerId::equals);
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
        afterCommit(() -> sendNow(taskId, eventName, payload, mayReceive));
    }

    private void sendNow(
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
        afterCommit(() -> sendUserEventNow(userId, eventName, payload));
    }

    private void sendUserEventNow(UUID userId, String eventName, Object payload) {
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

    // The app refetches as soon as an event arrives, so the change must already be
    // visible. A rolled back transaction sends nothing.
    private void afterCommit(Runnable send) {
        if (!TransactionSynchronizationManager.isSynchronizationActive()) {
            send.run();
            return;
        }
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                send.run();
            }
        });
    }

    private record TaskSubscriber(UUID userId, SseEmitter emitter) {
    }
}
