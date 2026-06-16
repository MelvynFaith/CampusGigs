package com.campusgigs.dto.request;

import com.campusgigs.domain.enums.DisputeStatus;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

public record DisputeResolutionRequest(
        @NotNull DisputeStatus resolution,
        BigDecimal freelancerAmount,
        String adminNotes) {
}
