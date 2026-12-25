package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Review;
import com.campusgigs.domain.Role;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.RoleName;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.UpdateUserRequest;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.dto.response.ReviewResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.dto.response.UserResponse;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.BidRepository;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.EscrowLockRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.ReviewRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class UserServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private ReviewRepository reviewRepository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private BidRepository bidRepository;

    @Mock
    private ContractRepository contractRepository;

    @Mock
    private MilestoneRepository milestoneRepository;

    @Mock
    private EscrowLockRepository escrowLockRepository;

    @Mock
    private ResourceAccessPolicy authProxy;

    @InjectMocks
    private UserService userService;

    @Test
    void getUser_whenUserExists_thenReturnsUser() {
        User user = user(UUID.randomUUID(), "mel");
        when(userRepository.findById(user.getId())).thenReturn(Optional.of(user));

        when(authProxy.currentUserId()).thenReturn(UUID.randomUUID());

        UserResponse response = userService.getUser(user.getId());

        assertThat(response.username()).isEqualTo("mel");
        assertThat(response.email()).isNull();
    }

    @Test
    void getUser_whenUserMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(userRepository.findById(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> userService.getUser(userId))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void getMe_whenCurrentUserExists_thenReturnsCurrentUser() {
        User user = user(UUID.randomUUID(), "me");
        when(authProxy.currentUserId()).thenReturn(user.getId());
        when(userRepository.findById(user.getId())).thenReturn(Optional.of(user));

        UserResponse response = userService.getMe();

        assertThat(response.id()).isEqualTo(user.getId());
    }

    @Test
    void getMe_whenCurrentUserMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(userRepository.findById(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> userService.getMe())
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void updateMe_whenProfileFieldsProvided_thenPersistsChanges() {
        User user = user(UUID.randomUUID(), "mel");
        when(authProxy.currentUserId()).thenReturn(user.getId());
        when(userRepository.findById(user.getId())).thenReturn(Optional.of(user));
        when(userRepository.existsByUsername("mel_updated")).thenReturn(false);
        when(userRepository.save(user)).thenReturn(user);

        UserResponse response = userService.updateMe(new UpdateUserRequest(
                "mel_updated",
                "Mel Updated",
                "New bio",
                List.of("Programming", "Design", "Programming")));

        assertThat(response.username()).isEqualTo("mel_updated");
        assertThat(response.fullName()).isEqualTo("Mel Updated");
        assertThat(response.bio()).isEqualTo("New bio");
        assertThat(response.skillTags()).containsExactly("Programming", "Design");
        verify(userRepository).save(user);
    }

    @Test
    void getReviewsForUser_whenUserExists_thenReturnsReviews() {
        User reviewed = user(UUID.randomUUID(), "reviewed");
        User reviewer = user(UUID.randomUUID(), "reviewer");
        reviewer.setReputationScore(new BigDecimal("4.50"));
        Review review = review(reviewed.getId(), reviewer.getId(), (short) 5, Instant.now());
        when(userRepository.findById(reviewed.getId())).thenReturn(Optional.of(reviewed));
        when(reviewRepository.findByReviewedUserId(reviewed.getId())).thenReturn(List.of(review));
        when(userRepository.findById(reviewer.getId())).thenReturn(Optional.of(reviewer));

        List<ReviewResponse> response = userService.getReviewsForUser(reviewed.getId());

        assertThat(response).hasSize(1);
        assertThat(response.getFirst().reviewerUsername()).isEqualTo("reviewer");
        assertThat(response.getFirst().reviewerReputationScore()).isEqualByComparingTo("4.50");
    }

    @Test
    void getReviewsForUser_whenUserMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(userRepository.findById(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> userService.getReviewsForUser(userId))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void getMyTasks_whenTasksExist_thenReturnsCurrentUsersTasks() {
        User client = user(UUID.randomUUID(), "client");
        Task task = task(client);
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(taskRepository.findByClientId(client.getId())).thenReturn(List.of(task));

        List<TaskResponse> response = userService.getMyTasks();

        assertThat(response).hasSize(1);
        assertThat(response.getFirst().clientId()).isEqualTo(client.getId());
    }

    @Test
    void getMyTasks_whenNoTasks_thenReturnsEmptyList() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(taskRepository.findByClientId(userId)).thenReturn(List.of());

        assertThat(userService.getMyTasks()).isEmpty();
    }

    @Test
    void getMyContracts_whenUserHasClientAndFreelancerContracts_thenReturnsDistinctContracts() {
        User client = user(UUID.randomUUID(), "client");
        User freelancer = user(UUID.randomUUID(), "freelancer");
        Contract contract = contract(task(client), client, freelancer, TaskStatus.IN_PROGRESS);
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(contractRepository.findByClientId(client.getId())).thenReturn(List.of(contract));
        when(contractRepository.findByFreelancerId(client.getId())).thenReturn(List.of(contract));
        when(escrowLockRepository.findByContractId(contract.getId())).thenReturn(Optional.empty());

        List<ContractResponse> response = userService.getMyContracts();

        assertThat(response).hasSize(1);
    }

    @Test
    void getMyContracts_whenNoContracts_thenReturnsEmptyList() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(contractRepository.findByClientId(userId)).thenReturn(List.of());
        when(contractRepository.findByFreelancerId(userId)).thenReturn(List.of());

        assertThat(userService.getMyContracts()).isEmpty();
    }

    @Test
    void recomputeReputationScore_whenReviewsExist_thenStoresWeightedScore() {
        User user = user(UUID.randomUUID(), "mel");
        when(userRepository.findById(user.getId())).thenReturn(Optional.of(user));
        when(reviewRepository.findByReviewedUserId(user.getId())).thenReturn(List.of(
                review(user.getId(), UUID.randomUUID(), (short) 5, Instant.now()),
                review(user.getId(), UUID.randomUUID(), (short) 3, Instant.now())));

        userService.recomputeReputationScore(user.getId());

        assertThat(user.getReputationScore()).isEqualByComparingTo("4.00");
        verify(userRepository).save(user);
    }

    @Test
    void recomputeReputationScore_whenUserMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(userRepository.findById(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> userService.recomputeReputationScore(userId))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    private User user(UUID id, String username) {
        Role role = new Role();
        role.setName(RoleName.ROLE_CLIENT);
        User user = new User();
        user.setId(id);
        user.setUsername(username);
        user.setEmail(username + "@example.com");
        user.setFullName(username);
        user.setRoles(Set.of(role));
        return user;
    }

    private Task task(User client) {
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setClient(client);
        task.setTitle("Task");
        task.setDescription("Description");
        task.setCategory("Design");
        task.setBudgetMin(new BigDecimal("50.00"));
        task.setBudgetMax(new BigDecimal("100.00"));
        task.setDeadline(Instant.now().plusSeconds(3600));
        return task;
    }

    private Contract contract(Task task, User client, User freelancer, TaskStatus status) {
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

    private Review review(UUID reviewedUserId, UUID reviewerUserId, short rating, Instant createdAt) {
        Review review = new Review() {
            @Override
            public Instant getCreatedAt() {
                return createdAt;
            }
        };
        review.setId(UUID.randomUUID());
        review.setReviewedUserId(reviewedUserId);
        review.setReviewerUserId(reviewerUserId);
        review.setContractId(UUID.randomUUID());
        review.setRating(rating);
        review.setComment("Great");
        return review;
    }
}
