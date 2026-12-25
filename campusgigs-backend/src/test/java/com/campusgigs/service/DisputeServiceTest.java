package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.DisputeEvidence;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.DisputeStatus;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.DisputeRequest;
import com.campusgigs.dto.request.DisputeResolutionRequest;
import com.campusgigs.dto.response.DisputeResponse;
import com.campusgigs.dto.response.EvidenceResponse;
import com.campusgigs.exception.ForbiddenException;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.DisputeEvidenceAttachmentRepository;
import com.campusgigs.repository.DisputeEvidenceRepository;
import com.campusgigs.repository.DisputeRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.TaskRepository;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class DisputeServiceTest {

    @Mock
    private DisputeRepository disputeRepository;

    @Mock
    private DisputeEvidenceRepository evidenceRepository;

    @Mock
    private DisputeEvidenceAttachmentRepository attachmentRepository;

    @Mock
    private ContractRepository contractRepository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private MilestoneRepository milestoneRepository;

    @Mock
    private EscrowFacade escrowFacade;

    @Mock
    private ContractEventPublisher eventPublisher;

    @Mock
    private ResourceAccessPolicy authProxy;

    @InjectMocks
    private DisputeService disputeService;

    @Test
    void raiseDispute_whenPendingReview_thenCreatesDisputeAndMovesContractToDisputed() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW);
        UUID userId = contract.getClient().getId();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));
        when(disputeRepository.existsActiveDisputeByContractId(contract.getId())).thenReturn(false);
        when(disputeRepository.save(any(Dispute.class))).thenAnswer(invocation -> savedDispute(invocation.getArgument(0)));
        emptyResponseLookups();

        DisputeResponse response = disputeService.raiseDispute(new DisputeRequest(contract.getId(), "Late delivery"));

        assertThat(response.status()).isEqualTo(DisputeStatus.RAISED);
        assertThat(contract.getStatus()).isEqualTo(TaskStatus.DISPUTED);
        verify(authProxy).requireContractParticipant(contract.getId());
    }

    @Test
    void raiseDispute_whenAlreadyActiveDispute_throwsException() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));
        when(disputeRepository.existsActiveDisputeByContractId(contract.getId())).thenReturn(true);

        assertThatThrownBy(() -> disputeService.raiseDispute(contract.getId(), contract.getClient().getId(), "Late"))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void raiseDispute_whenContractNotPendingReview_throwsException() {
        Contract contract = contract(TaskStatus.IN_PROGRESS);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        assertThatThrownBy(() -> disputeService.raiseDispute(contract.getId(), contract.getClient().getId(), "Late"))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void getDispute_whenDisputeExists_thenReturnsDispute() {
        Dispute dispute = dispute(DisputeStatus.RAISED);
        when(disputeRepository.findById(dispute.getId())).thenReturn(Optional.of(dispute));
        emptyResponseLookups();

        DisputeResponse response = disputeService.getDispute(dispute.getId());

        assertThat(response.id()).isEqualTo(dispute.getId());
        verify(authProxy).requireDisputeParticipant(dispute.getId());
    }

    @Test
    void getDispute_whenMissing_thenThrowsException() {
        UUID disputeId = UUID.randomUUID();
        when(disputeRepository.findById(disputeId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> disputeService.getDispute(disputeId))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void submitEvidence_whenWindowOpen_thenSavesEvidence() {
        Dispute dispute = dispute(DisputeStatus.EVIDENCE_COLLECTION);
        User submitter = user("client");
        when(disputeRepository.findById(dispute.getId())).thenReturn(Optional.of(dispute));
        when(authProxy.currentUserId()).thenReturn(submitter.getId());
        when(evidenceRepository.save(any(DisputeEvidence.class))).thenAnswer(invocation -> {
            DisputeEvidence evidence = invocation.getArgument(0);
            evidence.setId(UUID.randomUUID());
            return evidence;
        });
        when(userRepository.findById(submitter.getId())).thenReturn(Optional.of(submitter));

        EvidenceResponse response = disputeService.submitEvidence(
                dispute.getId(), "Screenshot", List.of());

        assertThat(response.submittedByUserId()).isEqualTo(submitter.getId());
    }

    @Test
    void submitEvidence_whenNotEvidenceCollection_thenThrowsException() {
        Dispute dispute = dispute(DisputeStatus.RAISED);
        when(disputeRepository.findById(dispute.getId())).thenReturn(Optional.of(dispute));

        assertThatThrownBy(() -> disputeService.submitEvidence(
                dispute.getId(), "Screenshot", List.of()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void assignAdmin_whenRaised_thenMovesToUnderReview() {
        Dispute dispute = dispute(DisputeStatus.RAISED);
        UUID adminId = UUID.randomUUID();
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));
        when(authProxy.currentUserId()).thenReturn(adminId);
        when(disputeRepository.save(dispute)).thenReturn(dispute);
        emptyResponseLookups();

        DisputeResponse response = disputeService.assignAdmin(dispute.getId());

        assertThat(response.status()).isEqualTo(DisputeStatus.UNDER_REVIEW);
        assertThat(response.assignedAdminId()).isEqualTo(adminId);
    }

    @Test
    void assignAdmin_whenNotRaised_thenThrowsException() {
        Dispute dispute = dispute(DisputeStatus.UNDER_REVIEW);
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));

        assertThatThrownBy(() -> disputeService.assignAdmin(dispute.getId()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void openEvidenceWindow_whenUnderReview_thenSetsDeadlineAndStatus() {
        Dispute dispute = dispute(DisputeStatus.UNDER_REVIEW);
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));
        when(disputeRepository.save(dispute)).thenReturn(dispute);
        emptyResponseLookups();

        DisputeResponse response = disputeService.openEvidenceWindow(dispute.getId());

        assertThat(response.status()).isEqualTo(DisputeStatus.EVIDENCE_COLLECTION);
        assertThat(response.evidenceDeadline()).isAfter(Instant.now());
    }

    @Test
    void openEvidenceWindow_whenWrongStatus_thenThrowsException() {
        Dispute dispute = dispute(DisputeStatus.RAISED);
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));

        assertThatThrownBy(() -> disputeService.openEvidenceWindow(dispute.getId()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void beginDeliberation_whenEvidenceCollection_thenMovesToDeliberating() {
        Dispute dispute = dispute(DisputeStatus.EVIDENCE_COLLECTION);
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));
        when(disputeRepository.save(dispute)).thenReturn(dispute);
        emptyResponseLookups();

        DisputeResponse response = disputeService.beginDeliberation(dispute.getId());

        assertThat(response.status()).isEqualTo(DisputeStatus.DELIBERATING);
    }

    @Test
    void beginDeliberation_whenWrongStatus_thenThrowsException() {
        Dispute dispute = dispute(DisputeStatus.UNDER_REVIEW);
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));

        assertThatThrownBy(() -> disputeService.beginDeliberation(dispute.getId()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void resolveDispute_whenResolvedPartial_thenPartiallySettlesAndClosesDispute() {
        Contract contract = contract(TaskStatus.DISPUTED);
        Dispute dispute = dispute(DisputeStatus.DELIBERATING);
        dispute.setContractId(contract.getId());
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));
        when(disputeRepository.save(dispute)).thenReturn(dispute);
        emptyResponseLookups();

        DisputeResponse response = disputeService.resolveDispute(
                dispute.getId(),
                new DisputeResolutionRequest(DisputeStatus.RESOLVED_PARTIAL, new BigDecimal("40.00"), "split"));

        assertThat(response.status()).isEqualTo(DisputeStatus.RESOLVED_PARTIAL);
        assertThat(contract.getStatus()).isEqualTo(TaskStatus.PARTIALLY_SETTLED);
        verify(escrowFacade).partialSettle(contract, new BigDecimal("40.00"));
    }

    @Test
    void resolveDispute_whenPartialMissingAmount_thenThrowsException() {
        Contract contract = contract(TaskStatus.DISPUTED);
        Dispute dispute = dispute(DisputeStatus.DELIBERATING);
        dispute.setContractId(contract.getId());
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        assertThatThrownBy(() -> disputeService.resolveDispute(
                dispute.getId(), new DisputeResolutionRequest(DisputeStatus.RESOLVED_PARTIAL, null, "split")))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void withdrawDispute_whenRaisedByCurrentUser_thenWithdrawsAndRestoresPendingReview() {
        Contract contract = contract(TaskStatus.DISPUTED);
        Dispute dispute = dispute(DisputeStatus.RAISED);
        dispute.setContractId(contract.getId());
        dispute.setRaisedByUserId(contract.getClient().getId());
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));
        when(authProxy.currentUserId()).thenReturn(contract.getClient().getId());
        when(disputeRepository.save(dispute)).thenReturn(dispute);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));
        emptyResponseLookups();

        DisputeResponse response = disputeService.withdrawDispute(dispute.getId());

        assertThat(response.status()).isEqualTo(DisputeStatus.WITHDRAWN);
        assertThat(contract.getStatus()).isEqualTo(TaskStatus.PENDING_REVIEW);
    }

    @Test
    void withdrawDispute_whenAutoRaised_thenThrowsException() {
        Dispute dispute = dispute(DisputeStatus.RAISED);
        dispute.setRaisedByUserId(DisputeService.SYSTEM_ADMIN_UUID);
        when(disputeRepository.findByIdForUpdate(dispute.getId())).thenReturn(Optional.of(dispute));

        assertThatThrownBy(() -> disputeService.withdrawDispute(dispute.getId()))
                .isInstanceOf(ForbiddenException.class);
    }

    private void emptyResponseLookups() {
        when(evidenceRepository.findByDisputeIdOrderBySubmittedAtAsc(any())).thenReturn(List.of());
        when(userRepository.findAllById(List.of())).thenReturn(List.of());
    }

    private Dispute savedDispute(Dispute dispute) {
        dispute.setId(UUID.randomUUID());
        return dispute;
    }

    private User user(String username) {
        User user = new User();
        user.setId(UUID.randomUUID());
        user.setUsername(username);
        user.setFullName(username);
        user.setEmail(username + "@example.com");
        return user;
    }

    private Contract contract(TaskStatus status) {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setClient(client);
        task.setTitle("Task");
        task.setStatus(status);
        Contract contract = new Contract();
        contract.setId(UUID.randomUUID());
        contract.setTask(task);
        contract.setClient(client);
        contract.setFreelancer(freelancer);
        contract.setAgreedAmount(new BigDecimal("100.00"));
        contract.setDeadline(Instant.now().plusSeconds(3600));
        contract.setStatus(status);
        return contract;
    }

    private Dispute dispute(DisputeStatus status) {
        Dispute dispute = new Dispute();
        dispute.setId(UUID.randomUUID());
        dispute.setContractId(UUID.randomUUID());
        dispute.setRaisedByUserId(UUID.randomUUID());
        dispute.setReason("Late");
        dispute.setStatus(status);
        return dispute;
    }

    @Test
    void submitEvidence_whenDeadlinePassed_thenThrowsException() {
        Dispute dispute = dispute(DisputeStatus.EVIDENCE_COLLECTION);
        dispute.setEvidenceDeadline(Instant.now().minusSeconds(1));
        when(disputeRepository.findById(dispute.getId())).thenReturn(Optional.of(dispute));

        assertThatThrownBy(() -> disputeService.submitEvidence(
                dispute.getId(), "Too late", List.of()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }
}
