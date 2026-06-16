package com.campusgigs.service.ranking;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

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
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class ScoreWeightedStrategyTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private ReviewRepository reviewRepository;

    @Mock
    private ContractRepository contractRepository;

    @InjectMocks
    private ScoreWeightedStrategy strategy;

    @Test
    void rank_whenEqualPrices_thenGivesAllBidsFullPriceComponent() {
        Task task = task("Design");
        User first = user(new BigDecimal("3.00"));
        User second = user(new BigDecimal("3.00"));
        Bid bidOne = bid(first, "100.00");
        Bid bidTwo = bid(second, "100.00");
        when(reviewRepository.findByReviewedUserId(first.getId())).thenReturn(List.of());
        when(reviewRepository.findByReviewedUserId(second.getId())).thenReturn(List.of());
        when(userRepository.findById(first.getId())).thenReturn(Optional.of(first));
        when(userRepository.findById(second.getId())).thenReturn(Optional.of(second));
        when(contractRepository.findByFreelancerId(first.getId())).thenReturn(List.of());
        when(contractRepository.findByFreelancerId(second.getId())).thenReturn(List.of());

        List<Bid> ranked = strategy.rank(new ArrayList<>(List.of(bidOne, bidTwo)), task);

        assertThat(ranked).hasSize(2);
        assertThat(bidOne.getBidScore()).isEqualByComparingTo("0.70000");
        assertThat(bidTwo.getBidScore()).isEqualByComparingTo("0.70000");
    }

    @Test
    void rank_whenZeroHistory_thenUsesLaplaceSmoothing() {
        Task task = task("Design");
        User freelancer = user(new BigDecimal("3.00"));
        Bid bid = bid(freelancer, "100.00");
        when(reviewRepository.findByReviewedUserId(freelancer.getId())).thenReturn(List.of());
        when(userRepository.findById(freelancer.getId())).thenReturn(Optional.of(freelancer));
        when(contractRepository.findByFreelancerId(freelancer.getId())).thenReturn(List.of());

        strategy.rank(new ArrayList<>(List.of(bid)), task);

        assertThat(bid.getBidScore()).isEqualByComparingTo("0.70000");
    }

    @Test
    void rank_whenOldReviewsExist_thenAppliesReputationDecay() {
        Task task = task("Design");
        User freelancer = user(new BigDecimal("1.00"));
        Review recent = review(freelancer.getId(), (short) 5, Instant.now());
        Review old = review(freelancer.getId(), (short) 1, Instant.now().minusSeconds(100L * 24 * 3600));
        Bid bid = bid(freelancer, "100.00");
        when(reviewRepository.findByReviewedUserId(freelancer.getId())).thenReturn(List.of(recent, old));
        when(contractRepository.findByFreelancerId(freelancer.getId())).thenReturn(List.of());

        strategy.rank(new ArrayList<>(List.of(bid)), task);

        assertThat(bid.getBidScore()).isGreaterThan(new BigDecimal("0.85000"));
    }

    @Test
    void rank_whenFreelancerHasCompletedCategoryContracts_thenRaisesCompletionRate() {
        Task task = task("Design");
        User freelancer = user(new BigDecimal("3.00"));
        Bid bid = bid(freelancer, "100.00");
        Contract completed = contract(task, TaskStatus.COMPLETED);
        Contract anotherCompleted = contract(task, TaskStatus.COMPLETED);
        when(reviewRepository.findByReviewedUserId(freelancer.getId())).thenReturn(List.of());
        when(userRepository.findById(freelancer.getId())).thenReturn(Optional.of(freelancer));
        when(contractRepository.findByFreelancerId(freelancer.getId())).thenReturn(List.of(completed, anotherCompleted));

        strategy.rank(new ArrayList<>(List.of(bid)), task);

        assertThat(bid.getBidScore()).isEqualByComparingTo("0.76250");
    }

    private User user(BigDecimal reputation) {
        User user = new User();
        user.setId(UUID.randomUUID());
        user.setUsername("freelancer");
        user.setReputationScore(reputation);
        return user;
    }

    private Task task(String category) {
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setCategory(category);
        return task;
    }

    private Bid bid(User freelancer, String amount) {
        Bid bid = new Bid();
        bid.setId(UUID.randomUUID());
        bid.setFreelancer(freelancer);
        bid.setAmount(new BigDecimal(amount));
        return bid;
    }

    private Review review(UUID reviewedUserId, short rating, Instant createdAt) {
        Review review = new Review() {
            @Override
            public Instant getCreatedAt() {
                return createdAt;
            }
        };
        review.setReviewedUserId(reviewedUserId);
        review.setRating(rating);
        return review;
    }

    private Contract contract(Task task, TaskStatus status) {
        Contract contract = new Contract();
        contract.setTask(task);
        contract.setStatus(status);
        return contract;
    }
}
