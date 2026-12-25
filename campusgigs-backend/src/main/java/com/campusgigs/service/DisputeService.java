package com.campusgigs.service;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.DisputeEvidence;
import com.campusgigs.domain.DisputeEvidenceAttachment;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.DisputeStatus;
import com.campusgigs.domain.enums.MilestoneStatus;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.DisputeRequest;
import com.campusgigs.dto.request.DisputeResolutionRequest;
import com.campusgigs.dto.response.DisputeResponse;
import com.campusgigs.dto.response.EvidenceAttachmentResponse;
import com.campusgigs.dto.response.EvidenceResponse;
import com.campusgigs.exception.ForbiddenException;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.DisputeEvidenceAttachmentMeta;
import com.campusgigs.repository.DisputeEvidenceAttachmentRepository;
import com.campusgigs.repository.DisputeEvidenceRepository;
import com.campusgigs.repository.DisputeRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import com.campusgigs.service.attachment.AttachmentSupport;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
public class DisputeService {

    public static final UUID SYSTEM_ADMIN_UUID =
            UUID.fromString("00000000-0000-0000-0000-000000000000");

    private static final long EVIDENCE_WINDOW_SECONDS = 48L * 60L * 60L;

    private final DisputeRepository disputeRepository;
    private final DisputeEvidenceRepository evidenceRepository;
    private final DisputeEvidenceAttachmentRepository attachmentRepository;
    private final ContractRepository contractRepository;
    private final TaskRepository taskRepository;
    private final MilestoneRepository milestoneRepository;
    private final UserRepository userRepository;
    private final EscrowFacade escrowFacade;
    private final ContractEventPublisher eventPublisher;
    private final ResourceAccessPolicy authProxy;

    public DisputeService(
            DisputeRepository disputeRepository,
            DisputeEvidenceRepository evidenceRepository,
            DisputeEvidenceAttachmentRepository attachmentRepository,
            ContractRepository contractRepository,
            TaskRepository taskRepository,
            MilestoneRepository milestoneRepository,
            UserRepository userRepository,
            EscrowFacade escrowFacade,
            ContractEventPublisher eventPublisher,
            ResourceAccessPolicy authProxy) {
        this.disputeRepository = disputeRepository;
        this.evidenceRepository = evidenceRepository;
        this.attachmentRepository = attachmentRepository;
        this.contractRepository = contractRepository;
        this.taskRepository = taskRepository;
        this.milestoneRepository = milestoneRepository;
        this.userRepository = userRepository;
        this.escrowFacade = escrowFacade;
        this.eventPublisher = eventPublisher;
        this.authProxy = authProxy;
    }

    @Transactional
    public DisputeResponse raiseDispute(DisputeRequest request) {
        UUID userId = authProxy.currentUserId();
        lockContract(request.contractId());
        authProxy.requireContractParticipant(request.contractId());
        return response(raiseDispute(request.contractId(), userId, request.reason()));
    }

    @Transactional
    public Dispute raiseDispute(UUID contractId, UUID raisedByUserId, String reason) {
        Contract contract = lockContract(contractId);
        TaskStatus previousStatus = contract.getStatus();

        if (!SYSTEM_ADMIN_UUID.equals(raisedByUserId)
                && contract.getStatus() != TaskStatus.PENDING_REVIEW
                && !hasDeliveredMilestoneInProgress(contract)) {
            throw new InvalidStateTransitionException(
                    "Can only raise a dispute on delivered work. Current status: "
                            + contract.getStatus());
        }
        if (SYSTEM_ADMIN_UUID.equals(raisedByUserId)
                && contract.getStatus() != TaskStatus.IN_PROGRESS) {
            throw new InvalidStateTransitionException(
                    "Work was delivered in the meantime. Current status: "
                            + contract.getStatus());
        }
        if (disputeRepository.existsActiveDisputeByContractId(contractId)) {
            throw new InvalidStateTransitionException(
                    "An active dispute already exists for this contract");
        }

        Dispute dispute = new Dispute();
        dispute.setContractId(contractId);
        dispute.setRaisedByUserId(raisedByUserId);
        dispute.setReason(reason);
        dispute.setStatus(DisputeStatus.RAISED);
        Dispute savedDispute = disputeRepository.save(dispute);

        TaskStatus newStatus = SYSTEM_ADMIN_UUID.equals(raisedByUserId)
                ? TaskStatus.AUTO_DISPUTED
                : TaskStatus.DISPUTED;
        transitionContractAndTask(contract, newStatus);

        eventPublisher.publishDisputeRaised(savedDispute);
        eventPublisher.publishStatusChanged(contract, previousStatus, newStatus);
        return savedDispute;
    }

    @Transactional(readOnly = true)
    public DisputeResponse getDispute(UUID disputeId) {
        authProxy.requireDisputeParticipant(disputeId);
        return response(findDispute(disputeId));
    }

    @Transactional
    public EvidenceResponse submitEvidence(
            UUID disputeId,
            String description,
            List<MultipartFile> files) {
        authProxy.requireDisputeParticipant(disputeId);
        Dispute dispute = findDispute(disputeId);
        if (dispute.getStatus() != DisputeStatus.EVIDENCE_COLLECTION) {
            throw new InvalidStateTransitionException(
                    "Evidence can only be submitted during EVIDENCE_COLLECTION");
        }
        if (dispute.getEvidenceDeadline() != null
                && Instant.now().isAfter(dispute.getEvidenceDeadline())) {
            throw new InvalidStateTransitionException("The evidence window has closed");
        }
        if (description == null || description.isBlank()) {
            throw new IllegalStateException("Evidence description is required");
        }
        List<MultipartFile> attachmentFiles = AttachmentSupport.nonEmpty(files);
        AttachmentSupport.validate(attachmentFiles);

        UUID userId = authProxy.currentUserId();
        DisputeEvidence evidence = new DisputeEvidence();
        evidence.setDisputeId(disputeId);
        evidence.setSubmittedByUserId(userId);
        evidence.setDescription(description.trim());
        DisputeEvidence saved = evidenceRepository.save(evidence);

        List<EvidenceAttachmentResponse> attachments =
                persistAttachments(saved.getId(), disputeId, attachmentFiles);
        User user = userRepository.findById(userId).orElse(null);
        return EvidenceResponse.from(saved, user, attachments);
    }

    @Transactional(readOnly = true)
    public DisputeEvidenceAttachment getAttachment(
            UUID disputeId,
            UUID evidenceId,
            UUID attachmentId) {
        authProxy.requireDisputeParticipant(disputeId);
        DisputeEvidenceAttachment attachment = attachmentRepository.findById(attachmentId)
                .orElseThrow(() -> new ResourceNotFoundException("Attachment not found"));
        if (!attachment.getEvidenceId().equals(evidenceId)) {
            throw new ResourceNotFoundException("Attachment not found for evidence");
        }
        DisputeEvidence evidence = evidenceRepository.findById(evidenceId)
                .orElseThrow(() -> new ResourceNotFoundException("Evidence not found"));
        if (!evidence.getDisputeId().equals(disputeId)) {
            throw new ResourceNotFoundException("Evidence not found for dispute");
        }
        return attachment;
    }

    private List<EvidenceAttachmentResponse> persistAttachments(
            UUID evidenceId,
            UUID disputeId,
            List<MultipartFile> files) {
        List<EvidenceAttachmentResponse> responses = new ArrayList<>();
        for (MultipartFile file : files) {
            DisputeEvidenceAttachment attachment = new DisputeEvidenceAttachment();
            attachment.setEvidenceId(evidenceId);
            attachment.setFileName(AttachmentSupport.fileName(file));
            attachment.setContentType(file.getContentType());
            attachment.setFileSize(file.getSize());
            attachment.setData(AttachmentSupport.bytes(file));
            DisputeEvidenceAttachment savedAttachment = attachmentRepository.save(attachment);
            responses.add(new EvidenceAttachmentResponse(
                    savedAttachment.getId(),
                    savedAttachment.getFileName(),
                    savedAttachment.getContentType(),
                    savedAttachment.getFileSize(),
                    "/api/v1/disputes/" + disputeId
                            + "/evidence/" + evidenceId
                            + "/attachments/" + savedAttachment.getId()));
        }
        return responses;
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_ADMIN')")
    public DisputeResponse assignAdmin(UUID disputeId) {
        authProxy.requireAdmin();
        Dispute dispute = lockDispute(disputeId);
        requireDisputeStatus(dispute, DisputeStatus.RAISED);
        dispute.setAssignedAdminId(authProxy.currentUserId());
        dispute.setStatus(DisputeStatus.UNDER_REVIEW);
        return response(disputeRepository.save(dispute));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_ADMIN')")
    public DisputeResponse openEvidenceWindow(UUID disputeId) {
        authProxy.requireAdmin();
        Dispute dispute = lockDispute(disputeId);
        requireDisputeStatus(dispute, DisputeStatus.UNDER_REVIEW);
        dispute.setEvidenceDeadline(Instant.now().plusSeconds(EVIDENCE_WINDOW_SECONDS));
        dispute.setStatus(DisputeStatus.EVIDENCE_COLLECTION);
        return response(disputeRepository.save(dispute));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_ADMIN')")
    public DisputeResponse beginDeliberation(UUID disputeId) {
        authProxy.requireAdmin();
        Dispute dispute = lockDispute(disputeId);
        requireDisputeStatus(dispute, DisputeStatus.EVIDENCE_COLLECTION);
        dispute.setStatus(DisputeStatus.DELIBERATING);
        return response(disputeRepository.save(dispute));
    }

    @Transactional
    @PreAuthorize("hasAuthority('ROLE_ADMIN')")
    public DisputeResponse resolveDispute(
            UUID disputeId,
            DisputeResolutionRequest request) {
        authProxy.requireAdmin();
        Dispute dispute = lockDispute(disputeId);
        requireDisputeStatus(dispute, DisputeStatus.DELIBERATING);
        Contract contract = lockContract(dispute.getContractId());
        TaskStatus previousStatus = contract.getStatus();

        switch (request.resolution()) {
            case RESOLVED_CLIENT -> {
                escrowFacade.refundToClient(contract);
                transitionContractAndTask(contract, TaskStatus.REFUNDED);
            }
            case RESOLVED_FREELANCER -> {
                escrowFacade.releaseAll(contract);
                transitionContractAndTask(contract, TaskStatus.COMPLETED);
            }
            case RESOLVED_PARTIAL -> {
                if (request.freelancerAmount() == null) {
                    throw new InvalidStateTransitionException(
                            "freelancerAmount is required for RESOLVED_PARTIAL");
                }
                escrowFacade.partialSettle(contract, request.freelancerAmount());
                transitionContractAndTask(contract, TaskStatus.PARTIALLY_SETTLED);
            }
            default -> throw new InvalidStateTransitionException(
                    "Invalid dispute resolution: " + request.resolution());
        }

        dispute.resolve(
                request.resolution(),
                request.freelancerAmount(),
                request.adminNotes());
        Dispute savedDispute = disputeRepository.save(dispute);
        eventPublisher.publishStatusChanged(
                contract,
                previousStatus,
                contract.getStatus());
        return response(savedDispute);
    }

    @Transactional
    public DisputeResponse withdrawDispute(UUID disputeId) {
        Dispute dispute = lockDispute(disputeId);
        if (SYSTEM_ADMIN_UUID.equals(dispute.getRaisedByUserId())) {
            throw new ForbiddenException("Auto-raised disputes cannot be withdrawn");
        }
        if (!dispute.getRaisedByUserId().equals(authProxy.currentUserId())) {
            throw new ForbiddenException(
                    "Only the party who raised the dispute can withdraw it");
        }
        if (dispute.getStatus() != DisputeStatus.RAISED
                && dispute.getStatus() != DisputeStatus.UNDER_REVIEW) {
            throw new InvalidStateTransitionException(
                    "Cannot withdraw dispute in state: " + dispute.getStatus());
        }

        dispute.setStatus(DisputeStatus.WITHDRAWN);
        Dispute savedDispute = disputeRepository.save(dispute);

        Contract contract = lockContract(dispute.getContractId());
        TaskStatus restored = statusBeforeDispute(contract);
        transitionContractAndTask(contract, restored);
        eventPublisher.publishStatusChanged(contract, TaskStatus.DISPUTED, restored);
        return response(savedDispute);
    }

    private boolean hasDeliveredMilestoneInProgress(Contract contract) {
        return contract.isMilestoneBased()
                && contract.getStatus() == TaskStatus.IN_PROGRESS
                && hasMilestone(contract, Set.of(MilestoneStatus.DELIVERED));
    }

    private TaskStatus statusBeforeDispute(Contract contract) {
        boolean workLeft = contract.isMilestoneBased()
                && hasMilestone(
                        contract,
                        Set.of(MilestoneStatus.PENDING, MilestoneStatus.REVISION_REQUESTED));
        return workLeft ? TaskStatus.IN_PROGRESS : TaskStatus.PENDING_REVIEW;
    }

    private boolean hasMilestone(Contract contract, Set<MilestoneStatus> statuses) {
        return milestoneRepository.findByContractIdOrderByOrderIndexAsc(contract.getId())
                .stream()
                .anyMatch(milestone -> statuses.contains(milestone.getStatus()));
    }

    private void transitionContractAndTask(Contract contract, TaskStatus status) {
        contract.transitionTo(status);
        contract.getTask().transitionTo(status);
        contractRepository.save(contract);
        taskRepository.save(contract.getTask());
    }

    private void requireDisputeStatus(Dispute dispute, DisputeStatus status) {
        if (dispute.getStatus() != status) {
            throw new InvalidStateTransitionException(
                    "Dispute must be " + status
                            + ". Current status: " + dispute.getStatus());
        }
    }

    private Contract lockContract(UUID contractId) {
        return contractRepository.findByIdForUpdate(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found"));
    }

    private Dispute lockDispute(UUID disputeId) {
        return disputeRepository.findByIdForUpdate(disputeId)
                .orElseThrow(() -> new ResourceNotFoundException("Dispute not found"));
    }

    private Dispute findDispute(UUID disputeId) {
        return disputeRepository.findById(disputeId)
                .orElseThrow(() -> new ResourceNotFoundException("Dispute not found"));
    }

    @Transactional(readOnly = true)
    public List<DisputeResponse> getDisputesForContract(UUID contractId) {
        authProxy.requireContractParticipant(contractId);
        return disputeRepository.findByContractIdOrderByCreatedAtDesc(contractId)
                .stream()
                .map(this::response)
                .toList();
    }

    private DisputeResponse response(Dispute dispute) {
        List<DisputeEvidence> evidence =
                evidenceRepository.findByDisputeIdOrderBySubmittedAtAsc(dispute.getId());
        List<UUID> submitterIds = evidence.stream()
                .map(DisputeEvidence::getSubmittedByUserId)
                .distinct()
                .toList();
        List<User> submitters = userRepository.findAllById(submitterIds);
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
}
