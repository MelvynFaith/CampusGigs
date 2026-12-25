package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.BidStatus;
import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.BidRequest;
import com.campusgigs.dto.response.BidResponse;
import com.campusgigs.exception.ForbiddenException;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.BidRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import com.campusgigs.service.ranking.BidRankingStrategy;
import com.campusgigs.service.ranking.BidRankingStrategyFactory;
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
class BidServiceTest {

    @Mock
    private BidRepository bidRepository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private ResourceAccessPolicy authProxy;

    @Mock
    private BidRankingStrategyFactory rankingStrategyFactory;

    @Mock
    private ContractEventPublisher eventPublisher;

    @Mock
    private BidRankingStrategy rankingStrategy;

    @InjectMocks
    private BidService bidService;

    @Test
    void submitBid_whenTaskOpenAndFreelancerEligible_thenSavesRankedBid() {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = task(client, TaskStatus.OPEN);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(freelancer.getId());
        when(userRepository.findById(freelancer.getId())).thenReturn(Optional.of(freelancer));
        when(bidRepository.findByTaskIdAndFreelancerId(task.getId(), freelancer.getId())).thenReturn(Optional.empty());
        when(bidRepository.findByTaskId(task.getId())).thenReturn(List.of());
        when(rankingStrategyFactory.getStrategy(RankingStrategy.SCORE_WEIGHTED)).thenReturn(rankingStrategy);
        when(rankingStrategy.rank(any(), any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(bidRepository.save(any(Bid.class))).thenAnswer(invocation -> {
            Bid bid = invocation.getArgument(0);
            bid.setId(UUID.randomUUID());
            return bid;
        });

        BidResponse response = bidService.submitBid(
                task.getId(), new BidRequest(new BigDecimal("90.00"), "I can help", 5));

        assertThat(response.freelancerId()).isEqualTo(freelancer.getId());
        verify(bidRepository).saveAll(new ArrayList<>());
    }

    @Test
    void submitBid_whenTaskClosed_thenThrowsException() {
        Task task = task(user("client"), TaskStatus.CANCELLED);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));

        assertThatThrownBy(() -> bidService.submitBid(
                task.getId(), new BidRequest(new BigDecimal("90.00"), "I can help", 5)))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void submitBid_whenFreelancerIsClient_thenThrowsException() {
        User client = user("client");
        Task task = task(client, TaskStatus.OPEN);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(userRepository.findById(client.getId())).thenReturn(Optional.of(client));

        assertThatThrownBy(() -> bidService.submitBid(
                task.getId(), new BidRequest(new BigDecimal("90.00"), "I can help", 5)))
                .isInstanceOf(ForbiddenException.class);
    }

    @Test
    void getBidsForTask_whenTaskExists_thenRanksAndReturnsBids() {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = task(client, TaskStatus.OPEN);
        Bid bid = bid(task, freelancer, BidStatus.SUBMITTED);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(bidRepository.findByTaskId(task.getId())).thenReturn(List.of(bid));
        when(rankingStrategyFactory.getStrategy(RankingStrategy.SCORE_WEIGHTED)).thenReturn(rankingStrategy);
        when(rankingStrategy.rank(List.of(bid), task)).thenReturn(List.of(bid));

        List<BidResponse> response = bidService.getBidsForTask(task.getId(), null);

        assertThat(response).hasSize(1);
        verify(bidRepository, never()).saveAll(any());
    }

    @Test
    void getBidsForTask_whenTaskMissing_thenThrowsException() {
        UUID taskId = UUID.randomUUID();
        when(taskRepository.findById(taskId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> bidService.getBidsForTask(taskId, RankingStrategy.SCORE_WEIGHTED))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void shortlistBid_whenClientOwnsTask_thenShortlistsBid() {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = task(client, TaskStatus.OPEN);
        Bid bid = bid(task, freelancer, BidStatus.SUBMITTED);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(bidRepository.findById(bid.getId())).thenReturn(Optional.of(bid));
        when(bidRepository.findByTaskId(task.getId())).thenReturn(List.of(bid));
        when(rankingStrategyFactory.getStrategy(RankingStrategy.SCORE_WEIGHTED)).thenReturn(rankingStrategy);
        when(rankingStrategy.rank(List.of(bid), task)).thenReturn(List.of(bid));

        BidResponse response = bidService.shortlistBid(task.getId(), bid.getId());

        assertThat(response.status()).isEqualTo(BidStatus.SHORTLISTED);
    }

    @Test
    void shortlistBid_whenTaskNotOwned_thenThrowsException() {
        Task task = task(user("client"), TaskStatus.OPEN);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(UUID.randomUUID());

        assertThatThrownBy(() -> bidService.shortlistBid(task.getId(), UUID.randomUUID()))
                .isInstanceOf(ForbiddenException.class);
    }

    @Test
    void acceptBid_whenBidExists_thenAcceptsBid() {
        Bid bid = bid(task(user("client"), TaskStatus.OPEN), user("freelancer"), BidStatus.SUBMITTED);
        when(bidRepository.findById(bid.getId())).thenReturn(Optional.of(bid));

        bidService.acceptBid(bid.getId());

        assertThat(bid.getStatus()).isEqualTo(BidStatus.ACCEPTED);
        verify(bidRepository).save(bid);
    }

    @Test
    void acceptBid_whenBidMissing_thenThrowsException() {
        UUID bidId = UUID.randomUUID();
        when(bidRepository.findById(bidId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> bidService.acceptBid(bidId))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void voidAllBidsExcept_whenBidsExist_thenRejectsOtherBids() {
        UUID taskId = UUID.randomUUID();
        Bid bid = bid(task(user("client"), TaskStatus.OPEN), user("freelancer"), BidStatus.SUBMITTED);
        when(bidRepository.findByTaskIdExcluding(taskId, bid.getId())).thenReturn(List.of(bid));

        bidService.voidAllBidsExcept(taskId, bid.getId());

        assertThat(bid.getStatus()).isEqualTo(BidStatus.REJECTED);
    }

    @Test
    void voidAllBidsExcept_whenBidAlreadyTerminal_thenThrowsException() {
        UUID taskId = UUID.randomUUID();
        Bid bid = bid(task(user("client"), TaskStatus.OPEN), user("freelancer"), BidStatus.ACCEPTED);
        when(bidRepository.findByTaskIdExcluding(taskId, bid.getId())).thenReturn(List.of(bid));

        assertThatThrownBy(() -> bidService.voidAllBidsExcept(taskId, bid.getId()))
                .isInstanceOf(Bid.InvalidStateTransitionException.class);
    }

    @Test
    void voidAllBidsForTask_whenBidsExist_thenVoidsBids() {
        UUID taskId = UUID.randomUUID();
        Bid bid = bid(task(user("client"), TaskStatus.OPEN), user("freelancer"), BidStatus.SUBMITTED);
        when(bidRepository.findByTaskId(taskId)).thenReturn(List.of(bid));

        bidService.voidAllBidsForTask(taskId);

        assertThat(bid.getStatus()).isEqualTo(BidStatus.VOID);
    }

    @Test
    void voidAllBidsForTask_whenBidAlreadyTerminal_thenThrowsException() {
        UUID taskId = UUID.randomUUID();
        Bid bid = bid(task(user("client"), TaskStatus.OPEN), user("freelancer"), BidStatus.REJECTED);
        when(bidRepository.findByTaskId(taskId)).thenReturn(List.of(bid));

        assertThatThrownBy(() -> bidService.voidAllBidsForTask(taskId))
                .isInstanceOf(Bid.InvalidStateTransitionException.class);
    }

    private User user(String username) {
        User user = new User();
        user.setId(UUID.randomUUID());
        user.setUsername(username);
        user.setFullName(username);
        user.setEmail(username + "@example.com");
        return user;
    }

    private Task task(User client, TaskStatus status) {
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setClient(client);
        task.setTitle("Logo");
        task.setDescription("Design a logo");
        task.setCategory("Design");
        task.setBudgetMin(new BigDecimal("50.00"));
        task.setBudgetMax(new BigDecimal("100.00"));
        task.setDeadline(Instant.now().plusSeconds(3600));
        task.setStatus(status);
        task.setRankingStrategy(RankingStrategy.SCORE_WEIGHTED);
        return task;
    }

    private Bid bid(Task task, User freelancer, BidStatus status) {
        Bid bid = new Bid();
        bid.setId(UUID.randomUUID());
        bid.setTask(task);
        bid.setFreelancer(freelancer);
        bid.setAmount(new BigDecimal("90.00"));
        bid.setProposal("I can help");
        bid.setEstimatedDays(5);
        bid.setStatus(status);
        return bid;
    }
}
