package com.campusgigs.dto.response;

import com.campusgigs.domain.UserReport;
import com.campusgigs.domain.enums.ReportCategory;
import com.campusgigs.domain.enums.ReportStatus;
import java.time.Instant;
import java.util.UUID;

public record UserReportResponse(
        UUID id,
        String reporterUsername,
        String reportedUsername,
        ReportCategory category,
        String description,
        ReportStatus status,
        Instant createdAt,
        String adminNote) {

    public static UserReportResponse from(UserReport report) {
        return new UserReportResponse(
                report.getId(),
                report.getReporter().getUsername(),
                report.getReported().getUsername(),
                report.getCategory(),
                report.getDescription(),
                report.getStatus(),
                report.getCreatedAt(),
                report.getAdminNote());
    }
}
