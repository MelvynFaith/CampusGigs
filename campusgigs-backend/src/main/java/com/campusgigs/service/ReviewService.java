package com.campusgigs.service;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Review;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.ReviewRequest;
import com.campusgigs.dto.response.ReviewResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.ReviewRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ReviewService {

    private final ReviewRepository reviewRepository;
    private final ContractRepository contractRepository;
    private final UserRepository userRepository;
    private final ResourceAccessPolicy authProxy;
    private final UserService userService;

    public ReviewService(
            ReviewRepository reviewRepository,
            ContractRepository contractRepository,
            UserRepository userRepository,
            ResourceAccessPolicy authProxy,
            UserService userService) {
        this.reviewRepository = reviewRepository;
        this.contractRepository = contractRepository;
        this.userRepository = userRepository;
        this.authProxy = authProxy;
        this.userService = userService;
    }

    @Transactional
    public ReviewResponse submitReview(UUID contractId, ReviewRequest request) {
        authProxy.requireContractParticipant(contractId);
        Contract contract = contractRepository.findById(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
        if (contract.getStatus() != TaskStatus.COMPLETED) {
            throw new InvalidStateTransitionException(
                    "Reviews can only be submitted for completed contracts");
        }

        UUID reviewerId = authProxy.currentUserId();
        if (reviewRepository.findByContractIdAndReviewerUserId(contractId, reviewerId)
                .isPresent()) {
            throw new InvalidStateTransitionException(
                    "You have already reviewed this contract");
        }

        UUID reviewedUserId = reviewedUserId(contract, reviewerId);
        Review review = new Review();
        review.setContractId(contractId);
        review.setReviewerUserId(reviewerId);
        review.setReviewedUserId(reviewedUserId);
        review.setRating(request.rating());
        review.setComment(request.comment());

        Review savedReview = reviewRepository.save(review);
        userService.recomputeReputationScore(reviewedUserId);
        User reviewer = userRepository.findById(reviewerId).orElse(null);
        return ReviewResponse.from(savedReview, reviewer);
    }

    private UUID reviewedUserId(Contract contract, UUID reviewerId) {
        if (contract.getClient().getId().equals(reviewerId)) {
            return contract.getFreelancer().getId();
        }
        if (contract.getFreelancer().getId().equals(reviewerId)) {
            return contract.getClient().getId();
        }
        throw new UnauthorizedException("Only contract participants can review");
    }
}
