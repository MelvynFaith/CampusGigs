package com.campusgigs.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record DisputeRequest(
        @NotNull UUID contractId,
        @NotBlank String reason) {
}
