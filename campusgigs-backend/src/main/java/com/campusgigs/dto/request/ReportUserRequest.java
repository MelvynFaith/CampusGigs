package com.campusgigs.dto.request;

import com.campusgigs.domain.enums.ReportCategory;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

public record ReportUserRequest(
        @NotNull UUID reportedUserId,
        @NotNull ReportCategory category,
        @Size(max = 500) String description) {
}
