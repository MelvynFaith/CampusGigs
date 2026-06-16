package com.campusgigs.service.ranking;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Review;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.ReviewRepository;
import com.campusgigs.repository.UserRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Component;

@Component
public class ScoreWeightedStrategy implements BidRankingStrategy {

    private static final double PRICE_WEIGHT = 0.40;
    private static final double REPUTATION_WEIGHT = 0.35;
    private static final double COMPLETION_WEIGHT = 0.25;
    private static final double LAPLACE_ALPHA = 1.0;
    private static final double DECAY_LAMBDA = 0.05;

    private final UserRepository userRepository;
    private final ReviewRepository reviewRepository;
    private final ContractRepository contractRepository;

    public ScoreWeightedStrategy(
            UserRepository userRepository,
            ReviewRepository reviewRepository,
            ContractRepository contractRepository) {
        this.userRepository = userRepository;
        this.reviewRepository = reviewRepository;
        this.contractRepository = contractRepository;
    }

    @Override
    public List<Bid> rank(List<Bid> bids, Task task) {
        if (bids.isEmpty()) {
            return bids;
        }

        BigDecimal minAmount = bids.stream()
                .map(Bid::getAmount)
                .min(BigDecimal::compareTo)
                .orElseThrow();
        BigDecimal maxAmount = bids.stream()
                .map(Bid::getAmount)
                .max(BigDecimal::compareTo)
                .orElseThrow();

        bids.forEach(bid -> {
            UUID freelancerId = bid.getFreelancer().getId();
            double price = priceCompetitiveness(bid.getAmount(), minAmount, maxAmount);
            double reputation = reputationNormalized(freelancerId);
            double completion = completionRate(freelancerId, task.getCategory());
            double score = PRICE_WEIGHT * price
                    + REPUTATION_WEIGHT * reputation
                    + COMPLETION_WEIGHT * completion;
            bid.setBidScore(toScore(score));
        });

        bids.sort(Comparator.comparing(Bid::getBidScore).reversed());
        return bids;
    }

    private double priceCompetitiveness(
            BigDecimal amount,
            BigDecimal minAmount,
            BigDecimal maxAmount) {
        if (maxAmount.compareTo(minAmount) == 0) {
            return 1.0;
        }
        double range = maxAmount.subtract(minAmount).doubleValue();
        double distanceFromMinimum = amount.subtract(minAmount).doubleValue();
        return 1.0 - (distanceFromMinimum / range);
    }

    private double reputationNormalized(UUID freelancerId) {
        List<Review> reviews = reviewRepository.findByReviewedUserId(freelancerId);
        if (reviews.isEmpty()) {
            return storedReputationNormalized(freelancerId);
        }

        Instant now = Instant.now();
        double weightedSum = 0.0;
        double weightTotal = 0.0;
        for (Review review : reviews) {
            long daysSinceReview = Math.max(0L, Duration.between(review.getCreatedAt(), now).toDays());
            double weight = Math.exp(-DECAY_LAMBDA * daysSinceReview);
            weightedSum += review.getRating() * weight;
            weightTotal += weight;
        }
        return normalizeReputation(weightedSum / weightTotal);
    }

    private double storedReputationNormalized(UUID freelancerId) {
        return userRepository.findById(freelancerId)
                .map(User::getReputationScore)
                .map(BigDecimal::doubleValue)
                .map(this::normalizeReputation)
                .orElse(0.5);
    }

    private double normalizeReputation(double reputationScore) {
        return Math.min(1.0, Math.max(0.0, (reputationScore - 1.0) / 4.0));
    }

    private double completionRate(UUID freelancerId, String category) {
        List<Contract> contracts = contractRepository.findByFreelancerId(freelancerId).stream()
                .filter(contract -> category.equals(contract.getTask().getCategory()))
                .toList();
        long completed = contracts.stream()
                .filter(contract -> contract.getStatus() == TaskStatus.COMPLETED)
                .count();
        long total = contracts.size();
        return (completed + LAPLACE_ALPHA) / (total + 2 * LAPLACE_ALPHA);
    }

    private BigDecimal toScore(double score) {
        return BigDecimal.valueOf(score).setScale(5, RoundingMode.HALF_UP);
    }
}
