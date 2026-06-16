package com.campusgigs.dto.request;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

public record TopUpRequest(
        @NotNull @DecimalMin(value = "1.00", inclusive = true) BigDecimal amount) {
}
