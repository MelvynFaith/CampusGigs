package com.campusgigs.dto.response;

import com.campusgigs.domain.Review;
import com.campusgigs.domain.User;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record ReviewResponse(
        UUID id,
        UUID contractId,
        UUID reviewerUserId,
        String reviewerUsername,
        String reviewerProfilePictureUrl,
        BigDecimal reviewerReputationScore,
        UUID reviewedUserId,
        short rating,
        String comment,
        Instant createdAt) {

    public static ReviewResponse from(Review review, User reviewer) {
        return new ReviewResponse(
                review.getId(),
                review.getContractId(),
                review.getReviewerUserId(),
                reviewer == null ? null : reviewer.getUsername(),
                reviewer == null ? null : reviewer.getProfilePictureUrl(),
                reviewer == null ? BigDecimal.ZERO : reviewer.getReputationScore(),
                review.getReviewedUserId(),
                review.getRating(),
                review.getComment(),
                review.getCreatedAt());
    }
}
