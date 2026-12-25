package com.campusgigs.dto.response;

import com.campusgigs.domain.MilestoneTemplateData;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.domain.enums.TaskStatus;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record TaskResponse(
        UUID id,
        String title,
        String description,
        String category,
        List<String> skillTags,
        BigDecimal budgetMin,
        BigDecimal budgetMax,
        Instant deadline,
        int maxRevisions,
        boolean isMilestoneBased,
        TaskStatus status,
        RankingStrategy rankingStrategy,
        UUID clientId,
        String clientName,
        BigDecimal clientReputation,
        List<MilestoneTemplateData> milestones,
        List<String> attachmentUrls,
        Instant createdAt,
        Instant updatedAt,
        long bidCount) {

    public static TaskResponse from(Task task, long bidCount) {
        return new TaskResponse(
                task.getId(),
                task.getTitle(),
                task.getDescription(),
                task.getCategory(),
                task.getSkillTags(),
                task.getBudgetMin(),
                task.getBudgetMax(),
                task.getDeadline(),
                task.getMaxRevisions(),
                task.isMilestoneBased(),
                task.getStatus(),
                task.getRankingStrategy(),
                task.getClient().getId(),
                task.getClient().getUsername(),
                task.getClient().getReputationScore(),
                task.getMilestoneTemplates(),
                task.getAttachmentUrls(),
                task.getCreatedAt(),
                task.getUpdatedAt(),
                bidCount);
    }
}
