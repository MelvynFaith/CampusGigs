package com.campusgigs.service;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.Review;
import com.campusgigs.domain.User;
import com.campusgigs.dto.request.UpdateUserRequest;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.dto.response.ReviewResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.dto.response.UserResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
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
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserService {

    private static final double DECAY_LAMBDA = 0.05;
    private static final int REPUTATION_SCALE = 2;

    private final UserRepository userRepository;
    private final ReviewRepository reviewRepository;
    private final TaskRepository taskRepository;
    private final BidRepository bidRepository;
    private final ContractRepository contractRepository;
    private final MilestoneRepository milestoneRepository;
    private final EscrowLockRepository escrowLockRepository;
    private final ResourceAccessPolicy authProxy;

    public UserService(
            UserRepository userRepository,
            ReviewRepository reviewRepository,
            TaskRepository taskRepository,
            BidRepository bidRepository,
            ContractRepository contractRepository,
            MilestoneRepository milestoneRepository,
            EscrowLockRepository escrowLockRepository,
            ResourceAccessPolicy authProxy) {
        this.userRepository = userRepository;
        this.reviewRepository = reviewRepository;
        this.taskRepository = taskRepository;
        this.bidRepository = bidRepository;
        this.contractRepository = contractRepository;
        this.milestoneRepository = milestoneRepository;
        this.escrowLockRepository = escrowLockRepository;
        this.authProxy = authProxy;
    }

    @Transactional(readOnly = true)
    public UserResponse getUser(UUID userId) {
        User user = findUser(userId);
        return userId.equals(authProxy.currentUserId()) || authProxy.isAdmin()
                ? UserResponse.from(user)
                : UserResponse.publicProfile(user);
    }

    @Transactional(readOnly = true)
    public UserResponse getMe() {
        return UserResponse.from(findUser(authProxy.currentUserId()));
    }

    @Transactional
    public UserResponse updateMe(UpdateUserRequest request) {
        User user = findUser(authProxy.currentUserId());
        if (request.username() != null) {
            String username = request.username().trim();
            if (!username.equals(user.getUsername())
                    && userRepository.existsByUsername(username)) {
                throw new InvalidStateTransitionException("Username already in use");
            }
            user.setUsername(username);
        }
        if (request.fullName() != null) {
            user.setFullName(request.fullName());
        }
        if (request.bio() != null) {
            user.setBio(request.bio());
        }
        if (request.skillTags() != null) {
            user.setSkillTags(cleanSkillTags(request.skillTags()));
        }
        return UserResponse.from(userRepository.save(user));
    }

    @Transactional(readOnly = true)
    public List<ReviewResponse> getReviewsForUser(UUID userId) {
        findUser(userId);
        return reviewRepository.findByReviewedUserId(userId).stream()
                .map(review -> ReviewResponse.from(
                        review,
                        userRepository.findById(review.getReviewerUserId()).orElse(null)))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<TaskResponse> getMyTasks() {
        return taskRepository.findByClientId(authProxy.currentUserId()).stream()
                .map(task -> TaskResponse.from(
                        task,
                        bidRepository.countByTaskId(task.getId())))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<ContractResponse> getMyContracts() {
        UUID userId = authProxy.currentUserId();
        List<Contract> contracts = contractRepository.findByClientId(userId);
        List<Contract> freelancerContracts = contractRepository.findByFreelancerId(userId);
        return Stream.concat(contracts.stream(), freelancerContracts.stream())
                .distinct()
                .map(this::contractResponse)
                .toList();
    }

    @Transactional
    public void recomputeReputationScore(UUID userId) {
        User user = findUser(userId);
        List<Review> reviews = reviewRepository.findByReviewedUserId(userId);
        if (reviews.isEmpty()) {
            return;
        }

        Instant now = Instant.now();
        double weightedSum = 0.0;
        double weightTotal = 0.0;
        for (Review review : reviews) {
            long daysSinceReview = Math.max(
                    0L,
                    Duration.between(review.getCreatedAt(), now).toDays());
            double weight = Math.exp(-DECAY_LAMBDA * daysSinceReview);
            weightedSum += review.getRating() * weight;
            weightTotal += weight;
        }
        BigDecimal score = BigDecimal.valueOf(weightedSum / weightTotal)
                .setScale(REPUTATION_SCALE, RoundingMode.HALF_UP);
        user.setReputationScore(score);
        userRepository.save(user);
    }

    private ContractResponse contractResponse(Contract contract) {
        List<Milestone> milestones = contract.isMilestoneBased()
                ? milestoneRepository.findByContractIdOrderByOrderIndexAsc(contract.getId())
                : List.of();
        EscrowLock escrowLock = escrowLockRepository.findByContractId(contract.getId())
                .orElse(null);
        return ContractResponse.from(contract, milestones, escrowLock);
    }

    private User findUser(UUID userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private List<String> cleanSkillTags(List<String> skillTags) {
        return skillTags.stream()
                .map(String::trim)
                .filter(tag -> !tag.isEmpty())
                .collect(Collectors.collectingAndThen(
                        Collectors.toCollection(LinkedHashSet::new),
                        List::copyOf));
    }
}
