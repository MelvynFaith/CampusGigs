package com.campusgigs.dto.response;

import com.campusgigs.domain.DisputeEvidence;
import com.campusgigs.domain.User;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record EvidenceResponse(
        UUID id,
        UUID submittedByUserId,
        String submittedByUsername,
        String description,
        List<EvidenceAttachmentResponse> attachments,
        Instant submittedAt) {

    public static EvidenceResponse from(
            DisputeEvidence evidence,
            User user,
            List<EvidenceAttachmentResponse> attachments) {
        return new EvidenceResponse(
                evidence.getId(),
                evidence.getSubmittedByUserId(),
                user == null ? null : user.getUsername(),
                evidence.getDescription(),
                attachments,
                evidence.getSubmittedAt());
    }
}
