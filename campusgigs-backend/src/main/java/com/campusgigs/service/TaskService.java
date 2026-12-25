package com.campusgigs.service;

import com.campusgigs.domain.MilestoneTemplateData;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.TaskBuilder;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.MilestoneRequest;
import com.campusgigs.dto.request.TaskRequest;
import com.campusgigs.dto.response.BidResponse;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.exception.ForbiddenException;
import com.campusgigs.exception.InvalidRequestException;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.BidRepository;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.math.BigDecimal;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class TaskService {

    private final TaskRepository taskRepository;
    private final UserRepository userRepository;
    private final ContractRepository contractRepository;
    private final ResourceAccessPolicy authProxy;
    private final BidRepository bidRepository;
    private final BidService bidService;
    private final ContractService contractService;

    public TaskService(
            TaskRepository taskRepository,
            UserRepository userRepository,
            ContractRepository contractRepository,
            ResourceAccessPolicy authProxy,
            BidRepository bidRepository,
            BidService bidService,
            ContractService contractService) {
        this.taskRepository = taskRepository;
        this.userRepository = userRepository;
        this.contractRepository = contractRepository;
        this.authProxy = authProxy;
        this.bidRepository = bidRepository;
        this.bidService = bidService;
        this.contractService = contractService;
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public TaskResponse createTask(TaskRequest request) {
        if (request.budgetMin().compareTo(request.budgetMax()) > 0) {
            throw new InvalidRequestException("budgetMin must not exceed budgetMax");
        }
        User client = currentUser();
        List<MilestoneTemplateData> templates = milestoneTemplates(request);
        Task task = TaskBuilder.builder()
                .client(client)
                .title(request.title())
                .description(request.description())
                .category(request.category())
                .skillTags(request.skillTags())
                .budgetRange(request.budgetMin(), request.budgetMax())
                .deadline(request.deadline())
                .maxRevisions(request.maxRevisions())
                .milestoneBased(request.isMilestoneBased())
                .milestoneTemplates(templates)
                .attachmentUrls(request.attachmentUrls())
                .rankingStrategy(defaultRankingStrategy(request.rankingStrategy()))
                .build();
        return TaskResponse.from(taskRepository.save(task), 0);
    }

    @Transactional(readOnly = true)
    public Page<TaskResponse> getOpenTasks(
            String category,
            BigDecimal budgetMin,
            BigDecimal budgetMax,
            String search,
            Pageable pageable) {
        String normalizedCategory =
                (category == null || category.isBlank()) ? null : category;
        String normalizedSearch =
                (search == null || search.isBlank()) ? null : search.trim();
        return taskRepository
                .findOpenTasks(
                        normalizedCategory, 
                        budgetMin,
                        budgetMax,
                        normalizedSearch,
                        pageable)
                .map(task -> TaskResponse.from(task, bidRepository.countByTaskId(task.getId())));
    }

    @Transactional(readOnly = true)
    public TaskDetailResponse getTaskWithBids(
            UUID taskId,
            RankingStrategy rankingStrategy) {
        Task task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        List<BidResponse> bids = bidService.getBidsForTask(taskId, rankingStrategy);
        return new TaskDetailResponse(TaskResponse.from(task, bidRepository.countByTaskId(taskId)), bids);
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public ContractResponse selectBid(UUID taskId, UUID bidId) {
        Task task = findClientOwnedOpenTask(taskId);
        bidService.acceptBid(bidId);
        bidService.voidAllBidsExcept(taskId, bidId);
        ContractResponse contract = contractService.createFromBid(taskId, bidId);
        task.transitionTo(TaskStatus.IN_PROGRESS);
        taskRepository.save(task);
        return contract;
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public TaskResponse cancelTask(UUID taskId) {
        Task task = findClientOwnedOpenTask(taskId);
        if (contractRepository.findByTask_Id(taskId).isPresent()) {
            throw new InvalidStateTransitionException(
                    "Cannot cancel task after contract creation");
        }
        task.transitionTo(TaskStatus.CANCELLED);
        bidService.voidAllBidsForTask(taskId);
        return TaskResponse.from(
                taskRepository.save(task),
                bidRepository.countByTaskId(taskId));
    }

    private Task findClientOwnedOpenTask(UUID taskId) {
        Task task = taskRepository.findByIdForUpdate(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        if (!task.getClient().getId().equals(authProxy.currentUserId())) {
            throw new ForbiddenException("Task ownership required");
        }
        if (task.getStatus() != TaskStatus.OPEN) {
            throw new InvalidStateTransitionException(
                    "Task must be OPEN. Current status: " + task.getStatus());
        }
        return task;
    }

    private User currentUser() {
        return userRepository.findById(authProxy.currentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private List<MilestoneTemplateData> milestoneTemplates(TaskRequest request) {
        if (!request.isMilestoneBased()) {
            return List.of();
        }
        if (request.milestones() == null || request.milestones().isEmpty()) {
            throw new InvalidRequestException(
                    "Milestones are required for milestone-based tasks");
        }
        int totalPercentage = request.milestones().stream()
                .mapToInt(MilestoneRequest::percentage)
                .sum();
        if (totalPercentage != 100) {
            throw new InvalidRequestException("Milestone percentages must add up to 100");
        }
        long distinctPositions = request.milestones().stream()
                .map(MilestoneRequest::orderIndex)
                .distinct()
                .count();
        if (distinctPositions != request.milestones().size()) {
            throw new InvalidRequestException("Each milestone needs its own orderIndex");
        }
        return request.milestones().stream()
                .map(this::milestoneTemplate)
                .toList();
    }

    private MilestoneTemplateData milestoneTemplate(MilestoneRequest request) {
        return new MilestoneTemplateData(
                request.title(),
                request.description(),
                request.percentage(),
                request.orderIndex(),
                request.dueDate() == null
                        ? null
                        : request.dueDate().atZone(ZoneOffset.UTC).toLocalDate());
    }

    private RankingStrategy defaultRankingStrategy(RankingStrategy strategy) {
        return strategy == null ? RankingStrategy.SCORE_WEIGHTED : strategy;
    }

    public record TaskDetailResponse(TaskResponse task, List<BidResponse> bids) {
    }
}
