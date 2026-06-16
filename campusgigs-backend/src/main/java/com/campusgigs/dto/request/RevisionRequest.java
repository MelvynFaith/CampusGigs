package com.campusgigs.dto.request;

import jakarta.validation.constraints.NotBlank;

public record RevisionRequest(
        @NotBlank String reason) {
}
