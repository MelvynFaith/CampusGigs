package com.campusgigs.dto.request;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

public record BidRequest(
        @NotNull @DecimalMin(value = "0.01", inclusive = true) @Digits(integer = 13, fraction = 2) BigDecimal amount,
        @NotBlank String proposal,
        @Min(1) int estimatedDays) {
}
