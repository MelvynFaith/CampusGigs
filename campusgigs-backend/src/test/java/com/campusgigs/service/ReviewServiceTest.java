package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Review;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.ReviewRequest;
import com.campusgigs.dto.response.ReviewResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.ReviewRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class ReviewServiceTest {

    @Mock
    private ReviewRepository reviewRepository;

    @Mock
    private ContractRepository contractRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private ResourceAccessPolicy authProxy;

    @Mock
    private UserService userService;

    @InjectMocks
    private ReviewService reviewService;

    @Test
    void submitReview_whenClientReviewsCompletedContract_thenSavesReviewAndRecomputesReputation() {
        User client = user("client");
        User freelancer = user("freelancer");
        Contract contract = contract(client, freelancer, TaskStatus.COMPLETED);
        when(contractRepository.findById(contract.getId())).thenReturn(Optional.of(contract));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(reviewRepository.findByContractIdAndReviewerUserId(contract.getId(), client.getId()))
                .thenReturn(Optional.empty());
        when(reviewRepository.save(any(Review.class))).thenAnswer(invocation -> {
            Review review = invocation.getArgument(0);
            review.setId(UUID.randomUUID());
            return review;
        });
        when(userRepository.findById(client.getId())).thenReturn(Optional.of(client));

        ReviewResponse response = reviewService.submitReview(
                contract.getId(), new ReviewRequest((short) 5, "Excellent"));

        assertThat(response.reviewedUserId()).isEqualTo(freelancer.getId());
        verify(userService).recomputeReputationScore(freelancer.getId());
    }

    @Test
    void submitReview_whenContractMissing_thenThrowsException() {
        UUID contractId = UUID.randomUUID();
        when(contractRepository.findById(contractId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> reviewService.submitReview(contractId, new ReviewRequest((short) 5, "Great")))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void submitReview_whenContractNotCompleted_thenThrowsException() {
        User client = user("client");
        User freelancer = user("freelancer");
        Contract contract = contract(client, freelancer, TaskStatus.PENDING_REVIEW);
        when(contractRepository.findById(contract.getId())).thenReturn(Optional.of(contract));

        assertThatThrownBy(() -> reviewService.submitReview(contract.getId(), new ReviewRequest((short) 5, "Great")))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    private User user(String username) {
        User user = new User();
        user.setId(UUID.randomUUID());
        user.setUsername(username);
        user.setFullName(username);
        user.setEmail(username + "@example.com");
        return user;
    }

    private Contract contract(User client, User freelancer, TaskStatus status) {
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setClient(client);
        task.setTitle("Task");
        task.setDeadline(Instant.now().plusSeconds(3600));
        Contract contract = new Contract();
        contract.setId(UUID.randomUUID());
        contract.setTask(task);
        contract.setClient(client);
        contract.setFreelancer(freelancer);
        contract.setAgreedAmount(new BigDecimal("100.00"));
        contract.setDeadline(task.getDeadline());
        contract.setStatus(status);
        return contract;
    }
}
