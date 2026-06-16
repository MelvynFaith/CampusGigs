package com.campusgigs.dto.response;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.enums.BidStatus;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record BidResponse(
        UUID id,
        UUID taskId,
        UUID freelancerId,
        String freelancerUsername,
        BigDecimal freelancerReputationScore,
        BigDecimal amount,
        String proposal,
        int estimatedDays,
        BidStatus status,
        BigDecimal bidScore,
        Instant createdAt) {

    public static BidResponse from(Bid bid) {
        return new BidResponse(
                bid.getId(),
                bid.getTask().getId(),
                bid.getFreelancer().getId(),
                bid.getFreelancer().getUsername(),
                bid.getFreelancer().getReputationScore(),
                bid.getAmount(),
                bid.getProposal(),
                bid.getEstimatedDays(),
                bid.getStatus(),
                bid.getBidScore(),
                bid.getCreatedAt());
    }
}
