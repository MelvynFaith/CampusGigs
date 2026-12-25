package com.campusgigs.service;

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
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BidService {

    private final BidRepository bidRepository;
    private final TaskRepository taskRepository;
    private final UserRepository userRepository;
    private final ResourceAccessPolicy authProxy;
    private final BidRankingStrategyFactory rankingStrategyFactory;
    private final ContractEventPublisher eventPublisher;

    public BidService(
            BidRepository bidRepository,
            TaskRepository taskRepository,
            UserRepository userRepository,
            ResourceAccessPolicy authProxy,
            BidRankingStrategyFactory rankingStrategyFactory,
            ContractEventPublisher eventPublisher) {
        this.bidRepository = bidRepository;
        this.taskRepository = taskRepository;
        this.userRepository = userRepository;
        this.authProxy = authProxy;
        this.rankingStrategyFactory = rankingStrategyFactory;
        this.eventPublisher = eventPublisher;
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_FREELANCER')")
    public BidResponse submitBid(UUID taskId, BidRequest request) {
        Task task = findOpenTask(taskId);
        User freelancer = currentUser();
        if (task.getClient().getId().equals(freelancer.getId())) {
            throw new ForbiddenException("Clients cannot bid on their own tasks");
        }
        bidRepository.findByTaskIdAndFreelancerId(taskId, freelancer.getId())
                .ifPresent(existing -> {
                    throw new InvalidStateTransitionException("Freelancer already submitted a bid");
                });

        Bid bid = new Bid();
        bid.setTask(task);
        bid.setFreelancer(freelancer);
        bid.setAmount(request.amount());
        bid.setProposal(request.proposal());
        bid.setEstimatedDays(request.estimatedDays());
        bid.setStatus(BidStatus.SUBMITTED);

        List<Bid> existingBids = new ArrayList<>(bidRepository.findByTaskId(taskId));
        List<Bid> bidsToRank = new ArrayList<>(existingBids);
        bidsToRank.add(bid);
        rank(bidsToRank, task, task.getRankingStrategy());

        Bid savedBid = bidRepository.save(bid);
        bidRepository.saveAll(existingBids);
        eventPublisher.publishBidSubmitted(savedBid);
        return BidResponse.from(savedBid);
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_FREELANCER')")
    public BidResponse updateBid(UUID taskId, UUID bidId, BidRequest request) {
        Task task = findOpenTask(taskId);
        User freelancer = currentUser();
        Bid bid = findBidForTask(taskId, bidId);
        if (!bid.getFreelancer().getId().equals(freelancer.getId())) {
            throw new ForbiddenException("Only the bid owner can edit this bid");
        }
        if (bid.getStatus() != BidStatus.SUBMITTED) {
            throw new InvalidStateTransitionException(
                    "Only submitted bids can be edited");
        }

        bid.setAmount(request.amount());
        bid.setProposal(request.proposal());
        bid.setEstimatedDays(request.estimatedDays());

        List<Bid> ranked = rank(
                bidRepository.findByTaskId(taskId),
                task,
                task.getRankingStrategy());
        bidRepository.saveAll(ranked);
        return BidResponse.from(bid);
    }

    /**
     * The task owner compares every bid. A freelancer sees only their own, so
     * nobody can undercut a competitor. Read only: the ranking chosen by a viewer
     * must not overwrite the stored scores.
     */
    @Transactional(readOnly = true)
    public List<BidResponse> getBidsForTask(UUID taskId, RankingStrategy rankingStrategy) {
        Task task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        UUID viewerId = authProxy.currentUserId();
        boolean seesAll = task.getClient().getId().equals(viewerId) || authProxy.isAdmin();
        List<Bid> bids = bidRepository.findByTaskId(taskId);
        return rank(bids, task, defaultStrategy(rankingStrategy, task)).stream()
                .filter(bid -> seesAll || bid.getFreelancer().getId().equals(viewerId))
                .map(BidResponse::from)
                .toList();
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public BidResponse shortlistBid(UUID taskId, UUID bidId) {
        Task task = findClientOwnedOpenTask(taskId);
        Bid bid = findBidForTask(taskId, bidId);
        if (bid.getStatus() != BidStatus.SUBMITTED && bid.getStatus() != BidStatus.SHORTLISTED) {
            throw new InvalidStateTransitionException(
                    "Only submitted bids can be shortlisted");
        }
        bid.setStatus(BidStatus.SHORTLISTED);
        List<Bid> ranked = rank(bidRepository.findByTaskId(taskId), task, task.getRankingStrategy());
        bidRepository.saveAll(ranked);
        return BidResponse.from(bid);
    }

    @Transactional
    public void acceptBid(UUID bidId) {
        Bid bid = bidRepository.findById(bidId)
                .orElseThrow(() -> new ResourceNotFoundException("Bid not found"));
        bid.transitionTo(BidStatus.ACCEPTED);
        bidRepository.save(bid);
    }

    @Transactional
    public void voidAllBidsExcept(UUID taskId, UUID acceptedBidId) {
        List<Bid> bids = bidRepository.findByTaskIdExcluding(taskId, acceptedBidId);
        bids.forEach(bid -> bid.transitionTo(BidStatus.REJECTED));
        bidRepository.saveAll(bids);
    }

    @Transactional
    public void voidAllBidsForTask(UUID taskId) {
        List<Bid> bids = bidRepository.findByTaskId(taskId);
        bids.forEach(bid -> bid.transitionTo(BidStatus.VOID));
        bidRepository.saveAll(bids);
    }

    private List<Bid> rank(List<Bid> bids, Task task, RankingStrategy rankingStrategy) {
        BidRankingStrategy strategy = rankingStrategyFactory.getStrategy(rankingStrategy);
        return strategy.rank(bids, task);
    }

    private RankingStrategy defaultStrategy(RankingStrategy rankingStrategy, Task task) {
        return rankingStrategy == null ? task.getRankingStrategy() : rankingStrategy;
    }

    private Task findOpenTask(UUID taskId) {
        Task task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        if (task.getStatus() != TaskStatus.OPEN) {
            throw new InvalidStateTransitionException(
                    "Task must be OPEN. Current status: " + task.getStatus());
        }
        return task;
    }

    private Task findClientOwnedOpenTask(UUID taskId) {
        Task task = findOpenTask(taskId);
        if (!task.getClient().getId().equals(authProxy.currentUserId())) {
            throw new ForbiddenException("Task ownership required");
        }
        return task;
    }

    private Bid findBidForTask(UUID taskId, UUID bidId) {
        Bid bid = bidRepository.findById(bidId)
                .orElseThrow(() -> new ResourceNotFoundException("Bid not found"));
        if (!bid.getTask().getId().equals(taskId)) {
            throw new ResourceNotFoundException("Bid not found for task");
        }
        return bid;
    }

    private User currentUser() {
        return userRepository.findById(authProxy.currentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }
}
