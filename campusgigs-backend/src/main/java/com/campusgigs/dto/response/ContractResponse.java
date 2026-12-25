package com.campusgigs.dto.response;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.enums.EscrowStatus;
import com.campusgigs.domain.enums.MilestoneStatus;
import com.campusgigs.domain.enums.TaskStatus;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record ContractResponse(
        UUID id,
        UUID taskId,
        String taskTitle,
        UUID clientId,
        UUID freelancerId,
        BigDecimal agreedAmount,
        Instant deadline,
        int remainingRevisions,
        boolean isMilestoneBased,
        TaskStatus status,
        List<MilestoneResponse> milestones,
        EscrowStatus escrowStatus,
        BigDecimal escrowReleased,
        Instant createdAt,
        String deliveryNotes,
        List<DeliveryAttachmentResponse> deliveryAttachments) {

    public static ContractResponse from(
            Contract contract,
            List<Milestone> milestones,
            EscrowLock escrowLock) {
        return from(contract, milestones, escrowLock, List.of());
    }

    public static ContractResponse from(
            Contract contract,
            List<Milestone> milestones,
            EscrowLock escrowLock,
            List<DeliveryAttachmentResponse> deliveryAttachments) {
        return new ContractResponse(
                contract.getId(),
                contract.getTask().getId(),
                contract.getTask().getTitle(),
                contract.getClient().getId(),
                contract.getFreelancer().getId(),
                contract.getAgreedAmount(),
                contract.getDeadline(),
                contract.getRemainingRevisions(),
                contract.isMilestoneBased(),
                contract.getStatus(),
                milestones == null ? null : milestones.stream()
                        .map(MilestoneResponse::from)
                        .toList(),
                escrowLock == null ? null : escrowLock.getStatus(),
                escrowLock == null ? BigDecimal.ZERO : escrowLock.getReleasedAmount(),
                contract.getCreatedAt(),
                contract.getDeliveryNotes(),
                deliveryAttachments == null ? List.of() : deliveryAttachments);
    }

    public record MilestoneResponse(
            UUID id,
            int orderIndex,
            String title,
            int percentage,
            MilestoneStatus status,
            Instant dueDate,
            Instant deliveredAt,
            Instant acceptedAt) {

        public static MilestoneResponse from(Milestone milestone) {
            return new MilestoneResponse(
                    milestone.getId(),
                    milestone.getOrderIndex(),
                    milestone.getTitle(),
                    milestone.getPercentage(),
                    milestone.getStatus(),
                    milestone.getDueDate(),
                    milestone.getDeliveredAt(),
                    milestone.getAcceptedAt());
        }
    }
}
