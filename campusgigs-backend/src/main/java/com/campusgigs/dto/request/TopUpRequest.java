package com.campusgigs.dto.request;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

public record TopUpRequest(
        @NotNull
        @DecimalMin(value = "1.00", inclusive = true)
        @DecimalMax(value = "1000000000.00")
        @Digits(integer = 10, fraction = 2)
        BigDecimal amount) {
}
