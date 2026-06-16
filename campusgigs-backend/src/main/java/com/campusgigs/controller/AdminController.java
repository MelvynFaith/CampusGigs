package com.campusgigs.controller;

import com.campusgigs.domain.enums.DisputeStatus;
import com.campusgigs.domain.enums.ReportStatus;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.request.ReportResolutionRequest;
import com.campusgigs.dto.response.ApiResponse;
import com.campusgigs.dto.response.DisputeResponse;
import com.campusgigs.dto.response.TaskResponse;
import com.campusgigs.dto.response.UserReportResponse;
import com.campusgigs.service.AdminService;
import com.campusgigs.service.UserReportService;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/admin")
@PreAuthorize("hasAuthority('ROLE_ADMIN')")
public class AdminController {

    private final AdminService adminService;
    private final UserReportService userReportService;

    public AdminController(
            AdminService adminService,
            UserReportService userReportService) {
        this.adminService = adminService;
        this.userReportService = userReportService;
    }

    @GetMapping("/overview")
    public ResponseEntity<ApiResponse<AdminService.OverviewResponse>> getOverview() {
        AdminService.OverviewResponse overview = adminService.getOverview();
        return ResponseEntity.ok(ApiResponse.ok(overview, "Admin overview retrieved"));
    }

    @GetMapping("/users")
    public ResponseEntity<ApiResponse<Page<AdminService.AdminUserResponse>>> getAllUsers(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) Boolean active,
            Pageable pageable) {
        Page<AdminService.AdminUserResponse> users =
                adminService.getAllUsers(search, active, pageable);
        return ResponseEntity.ok(ApiResponse.ok(users, "Users retrieved"));
    }

    @PutMapping("/users/{userId}/deactivate")
    public ResponseEntity<ApiResponse<AdminService.AdminUserResponse>> deactivateUser(
            @PathVariable UUID userId) {
        AdminService.AdminUserResponse user = adminService.deactivateUser(userId);
        return ResponseEntity.ok(ApiResponse.ok(user, "User deactivated"));
    }

    @GetMapping("/tasks")
    public ResponseEntity<ApiResponse<Page<TaskResponse>>> getAllTasks(
            @RequestParam(required = false) TaskStatus status,
            @RequestParam(required = false) String search,
            Pageable pageable) {
        Page<TaskResponse> tasks = adminService.getAllTasks(status, search, pageable);
        return ResponseEntity.ok(ApiResponse.ok(tasks, "Tasks retrieved"));
    }

    @PutMapping("/tasks/{taskId}/remove")
    public ResponseEntity<ApiResponse<TaskResponse>> removeTask(
            @PathVariable UUID taskId) {
        TaskResponse task = adminService.removeTask(taskId);
        return ResponseEntity.ok(ApiResponse.ok(task, "Task removed"));
    }

    @GetMapping("/contracts")
    public ResponseEntity<ApiResponse<Page<AdminService.AdminContractResponse>>> getAllContracts(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) TaskStatus status,
            @RequestParam(required = false) Boolean overdue,
            Pageable pageable) {
        Page<AdminService.AdminContractResponse> contracts =
                adminService.getAllContracts(search, status, overdue, pageable);
        return ResponseEntity.ok(ApiResponse.ok(contracts, "Contracts retrieved"));
    }

    @PostMapping("/contracts/{contractId}/refund")
    public ResponseEntity<ApiResponse<AdminService.AdminContractResponse>> manualRefund(
            @PathVariable UUID contractId) {
        AdminService.AdminContractResponse contract = adminService.manualRefund(contractId);
        return ResponseEntity.ok(ApiResponse.ok(contract, "Contract refunded"));
    }

    @GetMapping("/disputes")
    public ResponseEntity<ApiResponse<Page<DisputeResponse>>> getAllDisputes(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) DisputeStatus status,
            Pageable pageable) {
        Page<DisputeResponse> disputes =
                adminService.getAllDisputes(search, status, pageable);
        return ResponseEntity.ok(ApiResponse.ok(disputes, "Disputes retrieved"));
    }

    @GetMapping("/audit-logs")
    public ResponseEntity<ApiResponse<Page<AdminService.AuditLogResponse>>> getAuditLogs(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) String entityType,
            Pageable pageable) {
        Page<AdminService.AuditLogResponse> logs =
                adminService.getAuditLogs(search, entityType, pageable);
        return ResponseEntity.ok(ApiResponse.ok(logs, "Audit logs retrieved"));
    }

    @GetMapping("/reports")
    public ResponseEntity<ApiResponse<Page<UserReportResponse>>> getReports(
            @RequestParam(required = false) ReportStatus status,
            Pageable pageable) {
        Page<UserReportResponse> reports = userReportService.getReports(status, pageable);
        return ResponseEntity.ok(ApiResponse.ok(reports, "Reports retrieved"));
    }

    @PatchMapping("/reports/{reportId}/resolve")
    public ResponseEntity<ApiResponse<UserReportResponse>> resolveReport(
            @PathVariable UUID reportId,
            @Valid @RequestBody ReportResolutionRequest request) {
        UserReportResponse report = userReportService.resolveReport(
                reportId,
                request.status(),
                request.adminNote());
        return ResponseEntity.ok(ApiResponse.ok(report, "Report resolved"));
    }
}
