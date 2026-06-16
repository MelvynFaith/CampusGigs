package com.campusgigs.dto.response;

import com.campusgigs.repository.DisputeEvidenceAttachmentMeta;
import java.util.UUID;

public record EvidenceAttachmentResponse(
        UUID id,
        String fileName,
        String contentType,
        long fileSize,
        String downloadUrl) {

    public static EvidenceAttachmentResponse from(
            DisputeEvidenceAttachmentMeta meta,
            UUID disputeId) {
        return new EvidenceAttachmentResponse(
                meta.getId(),
                meta.getFileName(),
                meta.getContentType(),
                meta.getFileSize(),
                downloadUrl(disputeId, meta.getEvidenceId(), meta.getId()));
    }

    private static String downloadUrl(UUID disputeId, UUID evidenceId, UUID attachmentId) {
        return "/api/v1/disputes/" + disputeId
                + "/evidence/" + evidenceId
                + "/attachments/" + attachmentId;
    }
}
