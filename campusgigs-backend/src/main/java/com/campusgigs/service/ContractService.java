package com.campusgigs.service;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.ContractDeliveryAttachment;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.MilestoneTemplateData;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.enums.MilestoneStatus;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.RevisionRequest;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.dto.response.DeliveryAttachmentResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.BidRepository;
import com.campusgigs.repository.ContractDeliveryAttachmentRepository;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.EscrowLockRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import com.campusgigs.service.attachment.AttachmentSupport;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.ZoneOffset;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
public class ContractService {

    private static final String REVISION_LIMIT_REASON =
            "No revisions left, dispute raised automatically. Client asked for: ";

    private final ContractRepository contractRepository;
    private final TaskRepository taskRepository;
    private final BidRepository bidRepository;
    private final MilestoneRepository milestoneRepository;
    private final EscrowLockRepository escrowLockRepository;
    private final ResourceAccessPolicy authProxy;
    private final EscrowFacade escrowFacade;
    private final DisputeService disputeService;
    private final ContractEventPublisher eventPublisher;
    private final ContractDeliveryAttachmentRepository deliveryAttachmentRepository;

    public ContractService(
            ContractRepository contractRepository,
            TaskRepository taskRepository,
            BidRepository bidRepository,
            MilestoneRepository milestoneRepository,
            EscrowLockRepository escrowLockRepository,
            ResourceAccessPolicy authProxy,
            EscrowFacade escrowFacade,
            DisputeService disputeService,
            ContractEventPublisher eventPublisher,
            ContractDeliveryAttachmentRepository deliveryAttachmentRepository) {
        this.contractRepository = contractRepository;
        this.taskRepository = taskRepository;
        this.bidRepository = bidRepository;
        this.milestoneRepository = milestoneRepository;
        this.escrowLockRepository = escrowLockRepository;
        this.authProxy = authProxy;
        this.escrowFacade = escrowFacade;
        this.disputeService = disputeService;
        this.eventPublisher = eventPublisher;
        this.deliveryAttachmentRepository = deliveryAttachmentRepository;
    }

    @Transactional
    public ContractResponse createFromBid(UUID taskId, UUID bidId) {
        Task task = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        Bid bid = bidRepository.findById(bidId)
                .orElseThrow(() -> new ResourceNotFoundException("Bid not found"));
        if (!bid.getTask().getId().equals(taskId)) {
            throw new ResourceNotFoundException("Bid not found for task");
        }

        Contract contract = new Contract();
        contract.setTask(task);
        contract.setClient(task.getClient());
        contract.setFreelancer(bid.getFreelancer());
        contract.setAcceptedBid(bid);
        contract.setAgreedAmount(bid.getAmount());
        contract.setDeadline(task.getDeadline());
        contract.setRemainingRevisions(task.getMaxRevisions());
        contract.setMilestoneBased(task.isMilestoneBased());
        contract.setStatus(TaskStatus.IN_PROGRESS);
        task.transitionTo(TaskStatus.IN_PROGRESS);

        Contract savedContract = contractRepository.save(contract);
        taskRepository.save(task);
        List<Milestone> milestones = createMilestones(savedContract, task);
        escrowFacade.lockForContract(savedContract);
        eventPublisher.publishStatusChanged(
                savedContract,
                TaskStatus.OPEN,
                TaskStatus.IN_PROGRESS);
        return response(savedContract, milestones);
    }

    @Transactional(readOnly = true)
    public ContractResponse getContract(UUID contractId) {
        authProxy.requireContractParticipant(contractId);
        Contract contract = findContract(contractId);
        return response(contract, milestones(contract));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_FREELANCER')")
    public ContractResponse markDelivered(
            UUID contractId,
            String notes,
            List<MultipartFile> files) {
        Contract contract = lockContract(contractId);
        authProxy.requireContractFreelancer(contractId);
        requireStatus(contract, TaskStatus.IN_PROGRESS);

        List<MultipartFile> proofFiles = AttachmentSupport.nonEmpty(files);
        AttachmentSupport.validate(proofFiles);
        if (notes != null && !notes.isBlank()) {
            contract.setDeliveryNotes(notes.trim());
        }
        persistDeliveryAttachments(contractId, proofFiles);

        if (contract.isMilestoneBased()) {
            Milestone milestone = currentDeliverableMilestone(contract);
            milestone.transitionTo(MilestoneStatus.DELIVERED);
            milestoneRepository.save(milestone);
            // Only the last milestone delivery moves the whole contract to
            // PENDING_REVIEW. Earlier milestones keep the contract IN_PROGRESS
            // so the freelancer can keep delivering subsequent milestones.
            if (hasDeliverableMilestone(contract)) {
                eventPublisher.publishMilestoneDelivered(contract, milestone);
                return response(contract, milestones(contract));
            }
        }
        transitionContractAndTask(contract, TaskStatus.PENDING_REVIEW);
        eventPublisher.publishStatusChanged(
                contract,
                TaskStatus.IN_PROGRESS,
                TaskStatus.PENDING_REVIEW);
        return response(contract, milestones(contract));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public ContractResponse acceptDelivery(UUID contractId) {
        Contract contract = lockContract(contractId);
        authProxy.requireContractClient(contractId);
        if (contract.isMilestoneBased()) {
            Milestone milestone = currentDeliveredMilestone(contract);
            return acceptMilestone(contractId, milestone.getId());
        }

        requireStatus(contract, TaskStatus.PENDING_REVIEW);
        escrowFacade.releaseAll(contract);
        transitionContractAndTask(contract, TaskStatus.COMPLETED);
        eventPublisher.publishStatusChanged(
                contract,
                TaskStatus.PENDING_REVIEW,
                TaskStatus.COMPLETED);
        return response(contract, milestones(contract));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public ContractResponse requestRevision(UUID contractId, RevisionRequest request) {
        Contract contract = lockContract(contractId);
        authProxy.requireContractClient(contractId);
        TaskStatus oldStatus = contract.getStatus();
        Milestone milestone = null;
        if (contract.isMilestoneBased()) {
            requireMilestoneReviewable(contract);
            milestone = currentDeliveredMilestone(contract);
        } else {
            requireStatus(contract, TaskStatus.PENDING_REVIEW);
        }

        if (contract.getRemainingRevisions() == 0) {
            eventPublisher.publishRevisionLimitReached(contract);
            disputeService.raiseDispute(
                    contractId,
                    contract.getClient().getId(),
                    REVISION_LIMIT_REASON + request.reason());
            return response(contract, milestones(contract));
        }

        if (milestone != null) {
            milestone.transitionTo(MilestoneStatus.REVISION_REQUESTED);
            milestoneRepository.save(milestone);
        }
        contract.decrementRevisions();
        transitionContractAndTask(contract, TaskStatus.IN_PROGRESS);
        eventPublisher.publishStatusChanged(contract, oldStatus, TaskStatus.IN_PROGRESS);
        eventPublisher.publishRevisionRequested(contract, request.reason());
        return response(contract, milestones(contract));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_CLIENT')")
    public ContractResponse acceptMilestone(UUID contractId, UUID milestoneId) {
        Contract contract = lockContract(contractId);
        authProxy.requireContractClient(contractId);
        requireMilestoneReviewable(contract);
        Milestone milestone = milestoneRepository.findById(milestoneId)
                .orElseThrow(() -> new ResourceNotFoundException("Milestone not found"));
        if (!milestone.getContract().getId().equals(contractId)) {
            throw new ResourceNotFoundException("Milestone not found for contract");
        }
        if (milestone.getStatus() != MilestoneStatus.DELIVERED) {
            throw new InvalidStateTransitionException(
                    "Only delivered milestones can be accepted");
        }

        TaskStatus oldStatus = contract.getStatus();
        milestone.transitionTo(MilestoneStatus.ACCEPTED);
        milestoneRepository.save(milestone);

        BigDecimal payoutAmount = contract.getAgreedAmount()
                .multiply(BigDecimal.valueOf(milestone.getPercentage()))
                .divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
        escrowFacade.releaseToFreelancer(contract, payoutAmount);

        eventPublisher.publishMilestoneAccepted(contract, milestone);

        if (milestoneRepository.allMilestonesAccepted(contractId)) {
            // Pays out what per-milestone rounding left in escrow.
            escrowFacade.releaseAll(contract);
            transitionContractAndTask(contract, TaskStatus.COMPLETED);
            eventPublisher.publishStatusChanged(
                    contract,
                    oldStatus,
                    TaskStatus.COMPLETED);
        } else {
            // Stays in review while other delivered milestones still wait for the
            // client and the freelancer has nothing left to deliver.
            TaskStatus newStatus = hasDeliverableMilestone(contract)
                    ? TaskStatus.IN_PROGRESS
                    : TaskStatus.PENDING_REVIEW;
            transitionContractAndTask(contract, newStatus);
            eventPublisher.publishStatusChanged(contract, oldStatus, newStatus);
        }
        return response(contract, milestones(contract));
    }

    private List<Milestone> createMilestones(Contract contract, Task task) {
        if (!task.isMilestoneBased()) {
            return List.of();
        }
        List<MilestoneTemplateData> templates = task.getMilestoneTemplates();
        if (templates == null || templates.isEmpty()) {
            throw new InvalidStateTransitionException(
                    "Milestone-based contracts require milestones");
        }
        int totalPercentage = templates.stream()
                .mapToInt(MilestoneTemplateData::percentage)
                .sum();
        if (totalPercentage != 100) {
            throw new InvalidStateTransitionException(
                    "Milestone percentages must sum to exactly 100");
        }
        List<Milestone> milestones = templates.stream()
                .map(template -> milestone(contract, template))
                .toList();
        return milestoneRepository.saveAll(milestones);
    }

    private Milestone milestone(
            Contract contract,
            MilestoneTemplateData template) {
        Milestone milestone = new Milestone();
        milestone.setContract(contract);
        milestone.setOrderIndex(template.orderIndex());
        milestone.setTitle(template.title());
        milestone.setDescription(template.description());
        milestone.setPercentage(template.percentage());
        milestone.setStatus(MilestoneStatus.PENDING);
        if (template.dueDate() != null) {
            milestone.setDueDate(template.dueDate()
                    .atStartOfDay(ZoneOffset.UTC)
                    .toInstant());
        }
        return milestone;
    }

    private Contract findContract(UUID contractId) {
        return contractRepository.findById(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
    }

    private Contract lockContract(UUID contractId) {
        return contractRepository.findByIdForUpdate(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
    }

    private void requireStatus(Contract contract, TaskStatus expectedStatus) {
        if (contract.getStatus() != expectedStatus) {
            throw new InvalidStateTransitionException(
                    "Contract must be " + expectedStatus
                            + ". Current status: " + contract.getStatus());
        }
    }

    // Milestones are reviewed one by one, so the contract can still be
    // IN_PROGRESS with later milestones to deliver.
    private void requireMilestoneReviewable(Contract contract) {
        if (contract.getStatus() != TaskStatus.IN_PROGRESS
                && contract.getStatus() != TaskStatus.PENDING_REVIEW) {
            throw new InvalidStateTransitionException(
                    "Milestones are frozen while contract is in "
                            + contract.getStatus() + " state");
        }
    }

    private Milestone currentDeliverableMilestone(Contract contract) {
        return milestones(contract).stream()
                .filter(milestone -> milestone.getStatus() == MilestoneStatus.PENDING
                        || milestone.getStatus() == MilestoneStatus.REVISION_REQUESTED)
                .min(Comparator.comparingInt(Milestone::getOrderIndex))
                .orElseThrow(() -> new InvalidStateTransitionException(
                        "No deliverable milestone found"));
    }

    private boolean hasDeliverableMilestone(Contract contract) {
        return milestones(contract).stream()
                .anyMatch(milestone -> milestone.getStatus() == MilestoneStatus.PENDING
                        || milestone.getStatus() == MilestoneStatus.REVISION_REQUESTED);
    }

    private Milestone currentDeliveredMilestone(Contract contract) {
        return milestones(contract).stream()
                .filter(milestone -> milestone.getStatus() == MilestoneStatus.DELIVERED)
                .min(Comparator.comparingInt(Milestone::getOrderIndex))
                .orElseThrow(() -> new InvalidStateTransitionException(
                        "No delivered milestone found"));
    }

    private void transitionContractAndTask(
            Contract contract,
            TaskStatus newStatus) {
        contract.transitionTo(newStatus);
        contract.getTask().transitionTo(newStatus);
        contractRepository.save(contract);
        taskRepository.save(contract.getTask());
    }

    private List<Milestone> milestones(Contract contract) {
        if (!contract.isMilestoneBased()) {
            return List.of();
        }
        return milestoneRepository.findByContractIdOrderByOrderIndexAsc(contract.getId());
    }

    private ContractResponse response(
            Contract contract,
            List<Milestone> milestones) {
        EscrowLock escrowLock = escrowLockRepository.findByContractId(contract.getId())
                .orElse(null);
        List<DeliveryAttachmentResponse> attachments =
                deliveryAttachmentRepository
                        .findByContractIdOrderByCreatedAtAsc(contract.getId())
                        .stream()
                        .map(DeliveryAttachmentResponse::from)
                        .toList();
        return ContractResponse.from(contract, milestones, escrowLock, attachments);
    }

    private void persistDeliveryAttachments(
            UUID contractId,
            List<MultipartFile> files) {
        for (MultipartFile file : files) {
            ContractDeliveryAttachment attachment = new ContractDeliveryAttachment();
            attachment.setContractId(contractId);
            attachment.setFileName(AttachmentSupport.fileName(file));
            attachment.setContentType(file.getContentType());
            attachment.setFileSize(file.getSize());
            attachment.setData(AttachmentSupport.bytes(file));
            deliveryAttachmentRepository.save(attachment);
        }
    }

    @Transactional(readOnly = true)
    public ContractDeliveryAttachment getDeliveryAttachment(
            UUID contractId,
            UUID attachmentId) {
        authProxy.requireContractParticipant(contractId);
        ContractDeliveryAttachment attachment = deliveryAttachmentRepository
                .findById(attachmentId)
                .orElseThrow(() -> new ResourceNotFoundException("Attachment not found"));
        if (!attachment.getContractId().equals(contractId)) {
            throw new ResourceNotFoundException("Attachment not found for contract");
        }
        return attachment;
    }

    @Transactional(readOnly = true)
    public ContractResponse getContractByTaskId(UUID taskId) {
        Contract contract = contractRepository.findByTask_Id(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
        authProxy.requireContractParticipant(contract.getId());
        List<Milestone> milestones = milestones(contract);
        return response(contract, milestones);
    }
}
