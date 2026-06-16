package com.campusgigs.dto.response;

import com.campusgigs.repository.ChatAttachmentMeta;
import java.util.UUID;

public record ChatAttachmentResponse(
        UUID id,
        String fileName,
        String contentType,
        long fileSize,
        String downloadUrl) {

    public static ChatAttachmentResponse from(
            ChatAttachmentMeta meta,
            UUID contractId) {
        return new ChatAttachmentResponse(
                meta.getId(),
                meta.getFileName(),
                meta.getContentType(),
                meta.getFileSize(),
                downloadUrl(contractId, meta.getMessageId(), meta.getId()));
    }

    private static String downloadUrl(UUID contractId, UUID messageId, UUID attachmentId) {
        return "/api/v1/contracts/" + contractId
                + "/messages/" + messageId
                + "/attachments/" + attachmentId;
    }
}
