package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.servlet.mvc.method.annotation.ResponseBodyEmitter;

class SseEmitterServiceTest {

    private final SseEmitterService service = new SseEmitterService();

    @AfterEach
    void clearTransaction() {
        TransactionSynchronizationManager.clear();
    }

    @Test
    void sendEvent_whenInTransaction_waitsForCommit() {
        UUID taskId = UUID.randomUUID();
        ResponseBodyEmitter emitter = service.createEmitter(taskId, UUID.randomUUID());
        TransactionSynchronizationManager.initSynchronization();

        service.sendTaskStatusEvent(taskId, Map.of("newStatus", "COMPLETED"));
        assertThat(pending(emitter)).hasSize(1); // only the opening comment

        TransactionSynchronizationManager.getSynchronizations()
                .forEach(TransactionSynchronization::afterCommit);
        assertThat(pending(emitter)).hasSizeGreaterThan(1);
    }

    private Iterable<?> pending(ResponseBodyEmitter emitter) {
        return (Iterable<?>) ReflectionTestUtils.getField(emitter, "earlySendAttempts");
    }
}
