package com.campusgigs.controller;

import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.dto.request.TaskRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.service.TaskService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.service.ContractService;

@RestController
@RequestMapping("/api/v1/tasks")
public class TaskController {

    private final TaskService taskService;
    private final ContractService contractService;

    public TaskController(TaskService taskService, ContractService contractService) {
        this.taskService = taskService;
        this.contractService = contractService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<Page<TaskResponse>>> getOpenTasks(
            @RequestParam(required = false) String category,
            @RequestParam(required = false) BigDecimal budgetMin,
            @RequestParam(required = false) BigDecimal budgetMax,
            @RequestParam(required = false) String search,
            Pageable pageable) {
        Page<TaskResponse> tasks = taskService.getOpenTasks(
                category,
                budgetMin,
                budgetMax,
                search,
                pageable);
        return ResponseEntity.ok(ApiResponse.ok(tasks, "Tasks retrieved"));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<TaskResponse>> createTask(
            @Valid @RequestBody TaskRequest request) {
        TaskResponse task = taskService.createTask(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(task, "Task created"));
    }

    @GetMapping("/{taskId}")
    public ResponseEntity<ApiResponse<TaskService.TaskDetailResponse>> getTask(
            @PathVariable UUID taskId,
            @RequestParam(required = false) RankingStrategy rankingStrategy) {
        TaskService.TaskDetailResponse response =
                taskService.getTaskWithBids(taskId, rankingStrategy);
        return ResponseEntity.ok(ApiResponse.ok(response, "Task retrieved"));
    }

    @PostMapping("/{taskId}/select-bid")
    public ResponseEntity<ApiResponse<ContractResponse>> selectBid(
            @PathVariable UUID taskId,
            @Valid @RequestBody SelectBidRequest request) {
        ContractResponse contract = taskService.selectBid(taskId, request.bidId());
        return ResponseEntity.ok(ApiResponse.ok(contract, "Bid selected"));
    }

    @PutMapping("/{taskId}/cancel")
    public ResponseEntity<ApiResponse<TaskResponse>> cancelTask(
            @PathVariable UUID taskId) {
        TaskResponse task = taskService.cancelTask(taskId);
        return ResponseEntity.ok(ApiResponse.ok(task, "Task cancelled"));
    }

    @GetMapping("/{taskId}/contract")
    public ResponseEntity<ApiResponse<ContractResponse>> getContractByTask(
            @PathVariable UUID taskId) {
        ContractResponse contract = contractService.getContractByTaskId(taskId);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Contract retrieved"));
    }

    public record SelectBidRequest(@NotNull UUID bidId) {
    }
}
