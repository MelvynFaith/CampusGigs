package com.campusgigs.dto.request;

import com.campusgigs.domain.enums.RankingStrategy;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Future;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

public record TaskRequest(
        @NotBlank @Size(max = 200) String title,
        @NotBlank String description,
        @NotBlank @Size(max = 100) String category,
        List<String> skillTags,
        @NotNull @DecimalMin(value = "0.00") @Digits(integer = 13, fraction = 2) BigDecimal budgetMin,
        @NotNull @DecimalMin(value = "0.00") @Digits(integer = 13, fraction = 2) BigDecimal budgetMax,
        @NotNull @Future Instant deadline,
        @Min(0) int maxRevisions,
        boolean isMilestoneBased,
        List<@Valid MilestoneRequest> milestones,
        List<String> attachmentUrls,
        RankingStrategy rankingStrategy) {
}
