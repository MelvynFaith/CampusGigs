package com.campusgigs.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.Instant;

public record MilestoneRequest(
        @NotBlank @Size(max = 200) String title,
        String description,
        @Min(1) @Max(100) int percentage,
        @Min(1) int orderIndex,
        Instant dueDate) {
}
