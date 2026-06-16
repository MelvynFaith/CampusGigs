package com.campusgigs.dto.response;

import com.campusgigs.domain.ChatMessage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record ChatMessageResponse(
        UUID id,
        UUID contractId,
        UUID senderId,
        String senderUsername,
        String body,
        List<ChatAttachmentResponse> attachments,
        Instant createdAt) {

    public static ChatMessageResponse from(
            ChatMessage message,
            String senderUsername,
            List<ChatAttachmentResponse> attachments) {
        return new ChatMessageResponse(
                message.getId(),
                message.getContractId(),
                message.getSenderId(),
                senderUsername,
                message.getBody(),
                attachments,
                message.getCreatedAt());
    }
}
