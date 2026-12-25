package com.campusgigs.service;

import com.campusgigs.domain.AuditLog;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.DisputeEvidence;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.Wallet;
import com.campusgigs.domain.enums.BidStatus;
import com.campusgigs.domain.enums.DisputeStatus;
import com.campusgigs.domain.enums.EscrowStatus;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.response.DisputeResponse;
import com.campusgigs.dto.response.EvidenceAttachmentResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.AuditLogRepository;
import com.campusgigs.repository.BidRepository;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.DisputeEvidenceAttachmentMeta;
import com.campusgigs.repository.DisputeEvidenceAttachmentRepository;
import com.campusgigs.repository.DisputeEvidenceRepository;
import com.campusgigs.repository.DisputeRepository;
import com.campusgigs.repository.EscrowLockRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.RefreshTokenRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.repository.WalletRepository;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AdminService {

    private static final List<TaskStatus> ACTIVE_CONTRACT_STATUSES = List.of(
            TaskStatus.IN_PROGRESS,
            TaskStatus.PENDING_REVIEW,
            TaskStatus.DISPUTED,
            TaskStatus.AUTO_DISPUTED);

    private static final Set<BidStatus> OPEN_BID_STATUSES = Set.of(
            BidStatus.SUBMITTED,
            BidStatus.SHORTLISTED);
    private static final Set<DisputeStatus> CLOSED_DISPUTE_STATUSES = Set.of(
            DisputeStatus.WITHDRAWN,
            DisputeStatus.RESOLVED_CLIENT,
            DisputeStatus.RESOLVED_FREELANCER,
            DisputeStatus.RESOLVED_PARTIAL);
    private static final List<EscrowStatus> LOCKED_ESCROW_STATUSES = List.of(
            EscrowStatus.LOCKED,
            EscrowStatus.PARTIALLY_RELEASED);

    private final UserRepository userRepository;
    private final WalletRepository walletRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final TaskRepository taskRepository;
    private final BidRepository bidRepository;
    private final ContractRepository contractRepository;
    private final EscrowLockRepository escrowLockRepository;
    private final MilestoneRepository milestoneRepository;
    private final DisputeRepository disputeRepository;
    private final DisputeEvidenceRepository evidenceRepository;
    private final DisputeEvidenceAttachmentRepository attachmentRepository;
    private final AuditLogRepository auditLogRepository;
    private final EscrowFacade escrowFacade;
    private final ContractEventPublisher eventPublisher;

    public AdminService(
            UserRepository userRepository,
            WalletRepository walletRepository,
            RefreshTokenRepository refreshTokenRepository,
            TaskRepository taskRepository,
            BidRepository bidRepository,
            ContractRepository contractRepository,
            EscrowLockRepository escrowLockRepository,
            MilestoneRepository milestoneRepository,
            DisputeRepository disputeRepository,
            DisputeEvidenceRepository evidenceRepository,
            DisputeEvidenceAttachmentRepository attachmentRepository,
            AuditLogRepository auditLogRepository,
            EscrowFacade escrowFacade,
            ContractEventPublisher eventPublisher) {
        this.userRepository = userRepository;
        this.walletRepository = walletRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.taskRepository = taskRepository;
        this.bidRepository = bidRepository;
        this.contractRepository = contractRepository;
        this.escrowLockRepository = escrowLockRepository;
        this.milestoneRepository = milestoneRepository;
        this.disputeRepository = disputeRepository;
        this.evidenceRepository = evidenceRepository;
        this.attachmentRepository = attachmentRepository;
        this.auditLogRepository = auditLogRepository;
        this.escrowFacade = escrowFacade;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public OverviewResponse getOverview() {
        return new OverviewResponse(
                userRepository.count(),
                contractRepository.countByStatusIn(ACTIVE_CONTRACT_STATUSES),
                escrowLockRepository.sumRemainingAmountByStatusIn(LOCKED_ESCROW_STATUSES));
    }

    @Transactional(readOnly = true)
    public Page<AdminUserResponse> getAllUsers(
            String search,
            Boolean active,
            Pageable pageable) {
        return userRepository.findAdminUsers(normalize(search), active, pageable)
                .map(this::adminUser);
    }

    @Transactional
    public AdminUserResponse deactivateUser(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        user.setActive(false);
        refreshTokenRepository.deleteByUserId(userId);
        return adminUser(userRepository.save(user));
    }

    @Transactional(readOnly = true)
    public Page<TaskResponse> getAllTasks(
            TaskStatus status,
            String search,
            Pageable pageable) {
        String statusName = status == null ? null : status.name();
        return taskRepository.findAdminTasks(statusName, normalize(search), pageable)
                .map(task -> TaskResponse.from(
                        task,
                        bidRepository.countByTaskId(task.getId())));
    }

    @Transactional
    public TaskResponse removeTask(UUID taskId) {
        contractRepository.findByTask_Id(taskId)
                .ifPresent(contract -> refund(contract.getId(), "Task removed by an admin"));
        Task task = taskRepository.findByIdForUpdate(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        task.setStatus(TaskStatus.CANCELLED);
        bidRepository.findByTaskId(taskId).stream()
                .filter(bid -> OPEN_BID_STATUSES.contains(bid.getStatus()))
                .forEach(bid -> bid.transitionTo(BidStatus.VOID));
        return TaskResponse.from(
                taskRepository.save(task),
                bidRepository.countByTaskId(taskId));
    }

    @Transactional(readOnly = true)
    public Page<AdminContractResponse> getAllContracts(
            String search,
            TaskStatus status,
            Boolean overdue,
            Pageable pageable) {
        Instant now = Instant.now();
        return contractRepository
                .findAdminContracts(normalize(search), status, overdue, now, pageable)
                .map(contract -> adminContract(contract, now));
    }

    @Transactional
    public AdminContractResponse manualRefund(UUID contractId) {
        return adminContract(refund(contractId, "Refunded by an admin"), Instant.now());
    }

    private Contract refund(UUID contractId, String reason) {
        Contract contract = contractRepository.findByIdForUpdate(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
        TaskStatus previousStatus = contract.getStatus();
        if (!ACTIVE_CONTRACT_STATUSES.contains(previousStatus)) {
            throw new InvalidStateTransitionException(
                    "Contract is already closed. Current status: " + previousStatus);
        }
        escrowFacade.refundToClient(contract);
        contract.transitionTo(TaskStatus.REFUNDED);
        contract.getTask().transitionTo(TaskStatus.REFUNDED);
        disputeRepository.findByContractId(contractId).stream()
                .filter(dispute -> !CLOSED_DISPUTE_STATUSES.contains(dispute.getStatus()))
                .forEach(dispute -> dispute.resolve(
                        DisputeStatus.RESOLVED_CLIENT, null, reason));
        eventPublisher.publishStatusChanged(contract, previousStatus, TaskStatus.REFUNDED);
        return contract;
    }

    @Transactional(readOnly = true)
    public Page<DisputeResponse> getAllDisputes(
            String search,
            DisputeStatus status,
            Pageable pageable) {
        return disputeRepository.findAdminDisputes(normalize(search), status, pageable)
                .map(this::disputeResponse);
    }

    @Transactional(readOnly = true)
    public Page<AuditLogResponse> getAuditLogs(
            String search,
            String entityType,
            Pageable pageable) {
        return auditLogRepository
                .findAdminAuditLogs(normalize(search), normalize(entityType), pageable)
                .map(this::auditLog);
    }

    private AdminUserResponse adminUser(User user) {
        Wallet wallet = walletRepository.findByUserId(user.getId()).orElse(null);
        return new AdminUserResponse(
                user.getId(),
                user.getUsername(),
                user.getEmail(),
                user.getFullName(),
                user.getReputationScore(),
                user.getTotalCompletedTasks(),
                wallet == null ? null : wallet.getBalance(),
                user.isActive());
    }

    private AdminContractResponse adminContract(Contract contract, Instant now) {
        EscrowLock escrowLock = escrowLockRepository.findByContractId(contract.getId())
                .orElse(null);
        List<MilestoneStatusResponse> milestones = contract.isMilestoneBased()
                ? milestoneRepository.findByContractIdOrderByOrderIndexAsc(contract.getId())
                        .stream()
                        .map(MilestoneStatusResponse::from)
                        .toList()
                : List.of();
        return new AdminContractResponse(
                contract.getId(),
                contract.getTask().getId(),
                contract.getTask().getTitle(),
                contract.getClient().getUsername(),
                contract.getFreelancer().getUsername(),
                contract.getAgreedAmount(),
                contract.getDeadline(),
                contract.getRemainingRevisions(),
                contract.isMilestoneBased(),
                contract.getStatus(),
                contract.getDeadline().isBefore(now)
                        && contract.getStatus() == TaskStatus.IN_PROGRESS,
                escrowLock == null ? null : escrowLock.getTotalAmount(),
                escrowLock == null ? null : escrowLock.getReleasedAmount(),
                escrowLock == null ? null : escrowLock.getStatus(),
                milestones);
    }

    private DisputeResponse disputeResponse(Dispute dispute) {
        List<DisputeEvidence> evidence =
                evidenceRepository.findByDisputeIdOrderBySubmittedAtAsc(dispute.getId());
        List<User> submitters = userRepository.findAllById(evidence.stream()
                .map(DisputeEvidence::getSubmittedByUserId)
                .distinct()
                .toList());
        return DisputeResponse.from(
                dispute,
                evidence,
                submitters,
                attachmentsByEvidence(dispute.getId(), evidence));
    }

    private Map<UUID, List<EvidenceAttachmentResponse>> attachmentsByEvidence(
            UUID disputeId,
            List<DisputeEvidence> evidence) {
        List<UUID> evidenceIds = evidence.stream()
                .map(DisputeEvidence::getId)
                .toList();
        if (evidenceIds.isEmpty()) {
            return Map.of();
        }
        return attachmentRepository.findByEvidenceIdIn(evidenceIds).stream()
                .collect(Collectors.groupingBy(
                        DisputeEvidenceAttachmentMeta::getEvidenceId,
                        Collectors.mapping(
                                meta -> EvidenceAttachmentResponse.from(meta, disputeId),
                                Collectors.toList())));
    }

    private AuditLogResponse auditLog(AuditLog log) {
        String actorUsername = log.getActorUserId() == null
                ? "System"
                : userRepository.findById(log.getActorUserId())
                        .map(User::getUsername)
                        .orElse("Unknown");
        return new AuditLogResponse(
                log.getId(),
                actorUsername,
                log.getEntityType(),
                log.getEntityId(),
                log.getAction(),
                log.getDetails(),
                log.getCreatedAt());
    }

    private String normalize(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }

    public record OverviewResponse(
            long totalUsers,
            long totalActiveContracts,
            BigDecimal totalEscrowLocked) {
    }

    public record AdminUserResponse(
            UUID id,
            String username,
            String email,
            String fullName,
            BigDecimal reputationScore,
            int completedTasksCount,
            BigDecimal walletBalance,
            boolean active) {
    }

    public record AdminContractResponse(
            UUID id,
            UUID taskId,
            String taskTitle,
            String clientUsername,
            String freelancerUsername,
            BigDecimal agreedAmount,
            Instant deadline,
            int remainingRevisions,
            boolean isMilestoneBased,
            TaskStatus status,
            boolean overdue,
            BigDecimal escrowTotal,
            BigDecimal escrowReleased,
            EscrowStatus escrowStatus,
            List<MilestoneStatusResponse> milestones) {
    }

    public record MilestoneStatusResponse(
            UUID id,
            int orderIndex,
            String title,
            int percentage,
            String status) {

        static MilestoneStatusResponse from(Milestone milestone) {
            return new MilestoneStatusResponse(
                    milestone.getId(),
                    milestone.getOrderIndex(),
                    milestone.getTitle(),
                    milestone.getPercentage(),
                    milestone.getStatus().name());
        }
    }

    public record AuditLogResponse(
            UUID id,
            String actorUsername,
            String entityType,
            UUID entityId,
            String action,
            Object details,
            Instant createdAt) {
    }
}
