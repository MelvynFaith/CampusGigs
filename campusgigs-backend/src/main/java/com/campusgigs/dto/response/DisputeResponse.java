package com.campusgigs.dto.response;

import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.DisputeEvidence;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.DisputeStatus;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

public record DisputeResponse(
        UUID id,
        UUID contractId,
        UUID raisedByUserId,
        UUID assignedAdminId,
        String reason,
        DisputeStatus status,
        String adminNotes,
        BigDecimal freelancerSettlementAmount,
        Instant evidenceDeadline,
        List<EvidenceResponse> evidence,
        Instant resolvedAt,
        Instant createdAt) {

    public static DisputeResponse from(
            Dispute dispute,
            List<DisputeEvidence> evidence,
            List<User> submitters,
            Map<UUID, List<EvidenceAttachmentResponse>> attachmentsByEvidence) {
        Map<UUID, User> usersById = submitters.stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));
        return new DisputeResponse(
                dispute.getId(),
                dispute.getContractId(),
                dispute.getRaisedByUserId(),
                dispute.getAssignedAdminId(),
                dispute.getReason(),
                dispute.getStatus(),
                dispute.getAdminNotes(),
                dispute.getFreelancerSettlementAmount(),
                dispute.getEvidenceDeadline(),
                evidence.stream()
                        .map(item -> EvidenceResponse.from(
                                item,
                                usersById.get(item.getSubmittedByUserId()),
                                attachmentsByEvidence.getOrDefault(
                                        item.getId(), List.of())))
                        .toList(),
                dispute.getResolvedAt(),
                dispute.getCreatedAt());
    }
}
