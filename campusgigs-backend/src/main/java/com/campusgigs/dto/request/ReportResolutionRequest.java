package com.campusgigs.dto.request;

import com.campusgigs.domain.enums.ReportStatus;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ReportResolutionRequest(
        @NotNull ReportStatus status,
        @Size(max = 1000) String adminNote) {
}
