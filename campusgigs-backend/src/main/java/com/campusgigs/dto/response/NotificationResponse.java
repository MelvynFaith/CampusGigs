package com.campusgigs.dto.response;

import com.campusgigs.domain.Notification;
import java.time.Instant;
import java.util.UUID;

public record NotificationResponse(
        UUID id,
        String type,
        String title,
        String body,
        String referenceType,
        UUID referenceId,
        UUID taskId,
        boolean read,
        Instant createdAt) {

    public static NotificationResponse from(Notification notification) {
        return new NotificationResponse(
                notification.getId(),
                notification.getType().name(),
                notification.getTitle(),
                notification.getBody(),
                notification.getReferenceType(),
                notification.getReferenceId(),
                notification.getTaskId(),
                notification.isRead(),
                notification.getCreatedAt());
    }
}
