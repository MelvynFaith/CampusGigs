package com.campusgigs.controller;

import com.campusgigs.dto.request.ReportUserRequest;
import com.campusgigs.dto.request.UpdateUserRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.ContractResponse;
import com.campusgigs.dto.response.ReviewResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.dto.response.UserReportResponse;
import com.campusgigs.dto.response.UserResponse;
import com.campusgigs.security.ResourceAccessPolicy;
import com.campusgigs.service.UserReportService;
import com.campusgigs.service.UserService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/users")
public class UserController {

    private final UserService userService;
    private final UserReportService userReportService;
    private final ResourceAccessPolicy authProxy;

    public UserController(
            UserService userService,
            UserReportService userReportService,
            ResourceAccessPolicy authProxy) {
        this.userService = userService;
        this.userReportService = userReportService;
        this.authProxy = authProxy;
    }

    @GetMapping("/{userId}")
    public ResponseEntity<ApiResponse<UserResponse>> getUser(
            @PathVariable UUID userId) {
        UserResponse user = userService.getUser(userId);
        return ResponseEntity.ok(ApiResponse.ok(user, "User retrieved"));
    }

    @GetMapping("/{userId}/reviews")
    public ResponseEntity<ApiResponse<List<ReviewResponse>>> getUserReviews(
            @PathVariable UUID userId) {
        List<ReviewResponse> reviews = userService.getReviewsForUser(userId);
        return ResponseEntity.ok(ApiResponse.ok(reviews, "Reviews retrieved"));
    }

    @GetMapping("/me")
    public ResponseEntity<ApiResponse<UserResponse>> getMe() {
        UserResponse user = userService.getMe();
        return ResponseEntity.ok(ApiResponse.ok(user, "User retrieved"));
    }

    @PutMapping("/me")
    public ResponseEntity<ApiResponse<UserResponse>> updateMe(
            @Valid @RequestBody UpdateUserRequest request) {
        UserResponse user = userService.updateMe(request);
        return ResponseEntity.ok(ApiResponse.ok(user, "Profile updated"));
    }

    @PostMapping("/{userId}/report")
    public ResponseEntity<ApiResponse<UserReportResponse>> reportUser(
            @PathVariable UUID userId,
            @Valid @RequestBody ReportUserRequest request) {
        if (!userId.equals(request.reportedUserId())) {
            throw new IllegalStateException("Reported user must match request path");
        }
        UserReportResponse report = userReportService.submitReport(
                authProxy.currentUserId(),
                request);
        return ResponseEntity.ok(ApiResponse.ok(report, "Report submitted"));
    }

    @GetMapping("/me/tasks")
    public ResponseEntity<ApiResponse<List<TaskResponse>>> getMyTasks() {
        List<TaskResponse> tasks = userService.getMyTasks();
        return ResponseEntity.ok(ApiResponse.ok(tasks, "Tasks retrieved"));
    }

    @GetMapping("/me/contracts")
    public ResponseEntity<ApiResponse<List<ContractResponse>>> getMyContracts() {
        List<ContractResponse> contracts = userService.getMyContracts();
        return ResponseEntity.ok(ApiResponse.ok(contracts, "Contracts retrieved"));
    }
}
