package com.campusgigs.service;

import com.campusgigs.domain.User;
import com.campusgigs.domain.UserReport;
import com.campusgigs.domain.enums.ReportStatus;
import com.campusgigs.dto.request.ReportUserRequest;
import com.campusgigs.dto.response.UserReportResponse;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.UserReportRepository;
import com.campusgigs.repository.UserRepository;
import java.time.Instant;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserReportService {

    private final UserRepository userRepository;
    private final UserReportRepository userReportRepository;

    public UserReportService(
            UserRepository userRepository,
            UserReportRepository userReportRepository) {
        this.userRepository = userRepository;
        this.userReportRepository = userReportRepository;
    }

    @Transactional
    public UserReportResponse submitReport(UUID reporterId, ReportUserRequest request) {
        UUID reportedId = request.reportedUserId();
        if (reporterId.equals(reportedId)) {
            throw new IllegalStateException("You cannot report yourself");
        }
        if (userReportRepository.existsByReporterIdAndReportedId(reporterId, reportedId)) {
            throw new IllegalStateException("User already reported");
        }

        User reporter = userRepository.findById(reporterId)
                .orElseThrow(() -> new ResourceNotFoundException("Reporter not found"));
        User reported = userRepository.findById(reportedId)
                .orElseThrow(() -> new ResourceNotFoundException("Reported user not found"));

        UserReport report = new UserReport();
        report.setReporter(reporter);
        report.setReported(reported);
        report.setCategory(request.category());
        report.setDescription(clean(request.description()));
        return UserReportResponse.from(userReportRepository.save(report));
    }

    @Transactional(readOnly = true)
    public Page<UserReportResponse> getReports(ReportStatus status, Pageable pageable) {
        Page<UserReport> reports = status == null
                ? userReportRepository.findAll(pageable)
                : userReportRepository.findByStatus(status, pageable);
        return reports.map(UserReportResponse::from);
    }

    @Transactional
    public UserReportResponse resolveReport(
            UUID reportId,
            ReportStatus newStatus,
            String adminNote) {
        if (newStatus == ReportStatus.PENDING) {
            throw new IllegalStateException("Report resolution status must be REVIEWED or DISMISSED");
        }
        UserReport report = userReportRepository.findById(reportId)
                .orElseThrow(() -> new ResourceNotFoundException("Report not found"));
        report.setStatus(newStatus);
        report.setResolvedAt(Instant.now());
        report.setAdminNote(clean(adminNote));
        return UserReportResponse.from(userReportRepository.save(report));
    }

    private String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
