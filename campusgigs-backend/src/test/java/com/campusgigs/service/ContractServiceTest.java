package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.MilestoneStatus;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.DeliverRequest;
import com.campusgigs.dto.request.RevisionRequest;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.BidRepository;
import com.campusgigs.repository.ContractDeliveryAttachmentRepository;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.EscrowLockRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.TaskRepository;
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
class ContractServiceTest {

    @Mock
    private ContractRepository contractRepository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private BidRepository bidRepository;

    @Mock
    private MilestoneRepository milestoneRepository;

    @Mock
    private EscrowLockRepository escrowLockRepository;

    @Mock
    private ResourceAccessPolicy authProxy;

    @Mock
    private EscrowFacade escrowFacade;

    @Mock
    private DisputeService disputeService;

    @Mock
    private ContractEventPublisher eventPublisher;

    @Mock
    private ContractDeliveryAttachmentRepository deliveryAttachmentRepository;

    @InjectMocks
    private ContractService contractService;

    @Test
    void createFromBid_whenTaskAndBidExist_thenCreatesContractAndLocksEscrow() {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = task(client, TaskStatus.OPEN);
        Bid bid = bid(task, freelancer);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(bidRepository.findById(bid.getId())).thenReturn(Optional.of(bid));
        when(contractRepository.save(any(Contract.class))).thenAnswer(invocation -> {
            Contract contract = invocation.getArgument(0);
            contract.setId(UUID.randomUUID());
            return contract;
        });
        when(escrowLockRepository.findByContractId(any())).thenReturn(Optional.empty());

        ContractResponse response = contractService.createFromBid(task.getId(), bid.getId());

        assertThat(response.status()).isEqualTo(TaskStatus.IN_PROGRESS);
        assertThat(task.getStatus()).isEqualTo(TaskStatus.IN_PROGRESS);
        verify(escrowFacade).lockForContract(any(Contract.class));
    }

    @Test
    void createFromBid_whenBidBelongsToDifferentTask_thenThrowsException() {
        Task task = task(user("client"), TaskStatus.OPEN);
        Bid bid = bid(task(user("other"), TaskStatus.OPEN), user("freelancer"));
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(bidRepository.findById(bid.getId())).thenReturn(Optional.of(bid));

        assertThatThrownBy(() -> contractService.createFromBid(task.getId(), bid.getId()))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void getContract_whenContractExists_thenReturnsContract() {
        Contract contract = contract(TaskStatus.IN_PROGRESS, false);
        when(contractRepository.findById(contract.getId())).thenReturn(Optional.of(contract));
        when(escrowLockRepository.findByContractId(contract.getId())).thenReturn(Optional.of(new EscrowLock()));

        ContractResponse response = contractService.getContract(contract.getId());

        assertThat(response.id()).isEqualTo(contract.getId());
        verify(authProxy).requireContractParticipant(contract.getId());
    }

    @Test
    void getContract_whenContractMissing_thenThrowsException() {
        UUID contractId = UUID.randomUUID();
        when(contractRepository.findById(contractId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> contractService.getContract(contractId))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void markDelivered_whenInProgress_thenMovesToPendingReview() {
        Contract contract = contract(TaskStatus.IN_PROGRESS, false);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        ContractResponse response = contractService.markDelivered(
                contract.getId(), "done", List.of());

        assertThat(response.status()).isEqualTo(TaskStatus.PENDING_REVIEW);
        verify(authProxy).requireContractFreelancer(contract.getId());
    }

    @Test
    void markDelivered_whenNotInProgress_thenThrowsException() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW, false);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        assertThatThrownBy(() -> contractService.markDelivered(contract.getId(), "done", List.of()));
    }

    @Test
    void acceptDelivery_whenPendingReviewNonMilestone_thenCompletesContract() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW, false);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        ContractResponse response = contractService.acceptDelivery(contract.getId());

        assertThat(response.status()).isEqualTo(TaskStatus.COMPLETED);
        verify(escrowFacade).releaseAll(contract);
        verify(eventPublisher).publishStatusChanged(contract, TaskStatus.PENDING_REVIEW, TaskStatus.COMPLETED);
    }

    @Test
    void acceptDelivery_whenNotPendingReview_thenThrowsException() {
        Contract contract = contract(TaskStatus.IN_PROGRESS, false);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        assertThatThrownBy(() -> contractService.acceptDelivery(contract.getId()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    @Test
    void requestRevision_whenRevisionsRemain_thenMovesBackToInProgress() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW, false);
        contract.setRemainingRevisions(1);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        ContractResponse response = contractService.requestRevision(
                contract.getId(), new RevisionRequest("Please adjust"));

        assertThat(response.status()).isEqualTo(TaskStatus.IN_PROGRESS);
        assertThat(contract.getRemainingRevisions()).isZero();
    }

    @Test
    void requestRevision_whenRevisionLimitReached_thenRaisesDispute() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW, false);
        contract.setRemainingRevisions(0);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));

        contractService.requestRevision(contract.getId(), new RevisionRequest("Please adjust"));

        verify(eventPublisher).publishRevisionLimitReached(contract);
        verify(disputeService).raiseDispute(
                eq(contract.getId()),
                eq(contract.getClient().getId()),
                contains("Please adjust"));
    }

    @Test
    void acceptMilestone_whenDeliveredAndLastMilestone_thenCompletesContract() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW, true);
        Milestone milestone = milestone(contract, MilestoneStatus.DELIVERED);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));
        when(milestoneRepository.findById(milestone.getId())).thenReturn(Optional.of(milestone));
        when(milestoneRepository.allMilestonesAccepted(contract.getId())).thenReturn(true);
        when(milestoneRepository.findByContractIdOrderByOrderIndexAsc(contract.getId())).thenReturn(List.of(milestone));

        ContractResponse response = contractService.acceptMilestone(contract.getId(), milestone.getId());

        assertThat(response.status()).isEqualTo(TaskStatus.COMPLETED);
        assertThat(milestone.getStatus()).isEqualTo(MilestoneStatus.ACCEPTED);
    }

    @Test
    void acceptMilestone_whenMilestoneNotDelivered_thenThrowsException() {
        Contract contract = contract(TaskStatus.PENDING_REVIEW, true);
        Milestone milestone = milestone(contract, MilestoneStatus.PENDING);
        when(contractRepository.findByIdForUpdate(contract.getId())).thenReturn(Optional.of(contract));
        when(milestoneRepository.findById(milestone.getId())).thenReturn(Optional.of(milestone));

        assertThatThrownBy(() -> contractService.acceptMilestone(contract.getId(), milestone.getId()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    private User user(String username) {
        User user = new User();
        user.setId(UUID.randomUUID());
        user.setUsername(username);
        user.setEmail(username + "@example.com");
        user.setFullName(username);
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
        task.setMaxRevisions(2);
        task.setStatus(status);
        return task;
    }

    private Bid bid(Task task, User freelancer) {
        Bid bid = new Bid();
        bid.setId(UUID.randomUUID());
        bid.setTask(task);
        bid.setFreelancer(freelancer);
        bid.setAmount(new BigDecimal("100.00"));
        bid.setProposal("I can help");
        bid.setEstimatedDays(5);
        return bid;
    }

    private Contract contract(TaskStatus status, boolean milestoneBased) {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = task(client, status);
        Contract contract = new Contract();
        contract.setId(UUID.randomUUID());
        contract.setTask(task);
        contract.setClient(client);
        contract.setFreelancer(freelancer);
        contract.setAgreedAmount(new BigDecimal("100.00"));
        contract.setDeadline(task.getDeadline());
        contract.setRemainingRevisions(2);
        contract.setMilestoneBased(milestoneBased);
        contract.setStatus(status);
        return contract;
    }

    private Milestone milestone(Contract contract, MilestoneStatus status) {
        Milestone milestone = new Milestone();
        milestone.setId(UUID.randomUUID());
        milestone.setContract(contract);
        milestone.setTitle("Phase");
        milestone.setOrderIndex(1);
        milestone.setPercentage(100);
        milestone.setStatus(status);
        return milestone;
    }
}
