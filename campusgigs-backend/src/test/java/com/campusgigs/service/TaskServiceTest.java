package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.TaskRequest;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.exception.InvalidStateTransitionException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.repository.ContractRepository;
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
import org.springframework.context.ApplicationContext;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;

@ExtendWith(MockitoExtension.class)
class TaskServiceTest {

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private ContractRepository contractRepository;

    @Mock
    private com.campusgigs.repository.BidRepository bidRepository;

    @Mock
    private ResourceAccessPolicy authProxy;

    @Mock
    private ApplicationContext applicationContext;

    @InjectMocks
    private TaskService taskService;

    @Test
    void createTask_whenValidRequest_thenCreatesOpenTask() {
        User client = user("client");
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(userRepository.findById(client.getId())).thenReturn(Optional.of(client));
        when(taskRepository.save(any(Task.class))).thenAnswer(invocation -> {
            Task task = invocation.getArgument(0);
            task.setId(UUID.randomUUID());
            return task;
        });

        TaskResponse response = taskService.createTask(request(false));

        assertThat(response.status()).isEqualTo(TaskStatus.OPEN);
        assertThat(response.clientId()).isEqualTo(client.getId());
    }

    @Test
    void createTask_whenCurrentUserMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(userRepository.findById(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> taskService.createTask(request(false)))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void getOpenTasks_whenFiltersProvided_thenDelegatesToQueryAndMaps() {
        User client = user("client");
        Task open = task(client, TaskStatus.OPEN);
        when(taskRepository.findOpenTasks(
                eq("Design"),
                any(),
                any(),
                eq("logo"),
                eq(PageRequest.of(0, 10))))
                .thenReturn(new PageImpl<>(List.of(open)));

        List<TaskResponse> response = taskService
                .getOpenTasks("Design", new BigDecimal("10.00"),
                        new BigDecimal("200.00"), "logo", PageRequest.of(0, 10))
                .getContent();

        assertThat(response).hasSize(1);
        assertThat(response.getFirst().id()).isEqualTo(open.getId());
    }

    @Test
    void getOpenTasks_whenBlankFilters_thenNormalizesToNull() {
        when(taskRepository.findOpenTasks(
                isNull(), isNull(), isNull(), isNull(), eq(PageRequest.of(0, 10))))
                .thenReturn(new PageImpl<>(List.of()));

        assertThat(taskService
                .getOpenTasks("  ", null, null, "  ", PageRequest.of(0, 10))
                .getContent())
                .isEmpty();
    }

    @Test
    void getTaskWithBids_whenTaskExists_thenReturnsTaskAndBids() {
        Task task = task(user("client"), TaskStatus.OPEN);
        BidServiceStub bidService = new BidServiceStub();
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(applicationContext.containsBean("bidService")).thenReturn(true);
        when(applicationContext.getBean("bidService")).thenReturn(bidService);

        TaskService.TaskDetailResponse response =
                taskService.getTaskWithBids(task.getId(), RankingStrategy.SCORE_WEIGHTED);

        assertThat(response.task().id()).isEqualTo(task.getId());
        assertThat(response.bids()).hasSize(1);
        assertThat(response.bids().getFirst()).isEqualTo("ranked");
    }

    @Test
    void getTaskWithBids_whenTaskMissing_thenThrowsException() {
        UUID taskId = UUID.randomUUID();
        when(taskRepository.findById(taskId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> taskService.getTaskWithBids(taskId, RankingStrategy.SCORE_WEIGHTED))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void selectBid_whenClientOwnsOpenTask_thenAcceptsBidVoidsOthersAndCreatesContract() {
        User client = user("client");
        Task task = task(client, TaskStatus.OPEN);
        UUID bidId = UUID.randomUUID();
        WorkflowStub workflowStub = new WorkflowStub();
        when(taskRepository.findByIdForUpdate(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(applicationContext.containsBean("bidService")).thenReturn(true);
        when(applicationContext.containsBean("contractService")).thenReturn(true);
        when(applicationContext.getBean("bidService")).thenReturn(workflowStub);
        when(applicationContext.getBean("contractService")).thenReturn(workflowStub);
        when(taskRepository.save(task)).thenReturn(task);

        Object response = taskService.selectBid(task.getId(), bidId);

        assertThat(response).isEqualTo("contract");
        assertThat(task.getStatus()).isEqualTo(TaskStatus.IN_PROGRESS);
        assertThat(workflowStub.acceptedBidId).isEqualTo(bidId);
    }

    @Test
    void selectBid_whenNotOwner_thenThrowsException() {
        Task task = task(user("client"), TaskStatus.OPEN);
        when(taskRepository.findByIdForUpdate(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(UUID.randomUUID());

        assertThatThrownBy(() -> taskService.selectBid(task.getId(), UUID.randomUUID()))
                .isInstanceOf(UnauthorizedException.class);
    }

    @Test
    void cancelTask_whenOpenTaskHasNoContract_thenCancelsAndVoidsBids() {
        User client = user("client");
        Task task = task(client, TaskStatus.OPEN);
        WorkflowStub workflowStub = new WorkflowStub();
        when(taskRepository.findByIdForUpdate(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(contractRepository.findByTask_Id(task.getId())).thenReturn(Optional.empty());
        when(applicationContext.containsBean("bidService")).thenReturn(true);
        when(applicationContext.getBean("bidService")).thenReturn(workflowStub);
        when(taskRepository.save(task)).thenReturn(task);

        TaskResponse response = taskService.cancelTask(task.getId());

        assertThat(response.status()).isEqualTo(TaskStatus.CANCELLED);
        assertThat(workflowStub.voidedTaskId).isEqualTo(task.getId());
    }

    @Test
    void cancelTask_whenContractExists_thenThrowsException() {
        User client = user("client");
        Task task = task(client, TaskStatus.OPEN);
        when(taskRepository.findByIdForUpdate(task.getId())).thenReturn(Optional.of(task));
        when(authProxy.currentUserId()).thenReturn(client.getId());
        when(contractRepository.findByTask_Id(task.getId())).thenReturn(Optional.of(new com.campusgigs.domain.Contract()));

        assertThatThrownBy(() -> taskService.cancelTask(task.getId()))
                .isInstanceOf(InvalidStateTransitionException.class);
    }

    private TaskRequest request(boolean milestoneBased) {
        return new TaskRequest(
                "Logo", "Design a logo", "Design", List.of("figma"),
                new BigDecimal("50.00"), new BigDecimal("100.00"),
                Instant.now().plusSeconds(3600), 2, milestoneBased, List.of(), List.of(),
                RankingStrategy.SCORE_WEIGHTED);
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
        task.setStatus(status);
        return task;
    }

    public static class BidServiceStub {
        public List<String> getBidsForTask(UUID taskId, RankingStrategy rankingStrategy) {
            return List.of("ranked");
        }
    }

    public static class WorkflowStub {
        UUID acceptedBidId;
        UUID voidedTaskId;

        public void acceptBid(UUID bidId) {
            acceptedBidId = bidId;
        }

        public void voidAllBidsExcept(UUID taskId, UUID bidId) {
        }

        public void voidAllBidsForTask(UUID taskId) {
            voidedTaskId = taskId;
        }

        public String createFromBid(UUID taskId, UUID bidId) {
            return "contract";
        }
    }
}
