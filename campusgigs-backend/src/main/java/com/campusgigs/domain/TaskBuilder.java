package com.campusgigs.domain;

import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.domain.enums.TaskStatus;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

public class TaskBuilder {

    private User client;
    private String title;
    private String description;
    private String category;
    private List<String> skillTags = new ArrayList<>();
    private BigDecimal budgetMin;
    private BigDecimal budgetMax;
    private Instant deadline;
    private int maxRevisions = 2;
    private boolean milestoneBased;
    private List<MilestoneTemplateData> milestoneTemplates = new ArrayList<>();
    private List<String> attachmentUrls = new ArrayList<>();
    private RankingStrategy rankingStrategy = RankingStrategy.SCORE_WEIGHTED;

    private TaskBuilder() {
    }

    public static TaskBuilder builder() {
        return new TaskBuilder();
    }

    public TaskBuilder client(User client) {
        this.client = client;
        return this;
    }

    public TaskBuilder title(String title) {
        this.title = title;
        return this;
    }

    public TaskBuilder description(String description) {
        this.description = description;
        return this;
    }

    public TaskBuilder category(String category) {
        this.category = category;
        return this;
    }

    public TaskBuilder skillTags(List<String> skillTags) {
        this.skillTags = skillTags;
        return this;
    }

    public TaskBuilder budgetRange(BigDecimal budgetMin, BigDecimal budgetMax) {
        this.budgetMin = budgetMin;
        this.budgetMax = budgetMax;
        return this;
    }

    public TaskBuilder deadline(Instant deadline) {
        this.deadline = deadline;
        return this;
    }

    public TaskBuilder maxRevisions(int maxRevisions) {
        this.maxRevisions = maxRevisions;
        return this;
    }

    public TaskBuilder milestoneBased(boolean milestoneBased) {
        this.milestoneBased = milestoneBased;
        return this;
    }

    public TaskBuilder milestoneTemplates(List<MilestoneTemplateData> templates) {
        this.milestoneTemplates = templates;
        return this;
    }

    public TaskBuilder attachmentUrls(List<String> attachmentUrls) {
        this.attachmentUrls = attachmentUrls;
        return this;
    }

    public TaskBuilder rankingStrategy(RankingStrategy rankingStrategy) {
        this.rankingStrategy = rankingStrategy;
        return this;
    }

    public Task build() {
        Objects.requireNonNull(client, "client is required");
        Objects.requireNonNull(title, "title is required");
        Objects.requireNonNull(description, "description is required");
        Objects.requireNonNull(category, "category is required");
        Objects.requireNonNull(budgetMin, "budgetMin is required");
        Objects.requireNonNull(budgetMax, "budgetMax is required");
        Objects.requireNonNull(deadline, "deadline is required");

        if (budgetMax.compareTo(budgetMin) < 0) {
            throw new IllegalArgumentException("budgetMax must be greater than or equal to budgetMin");
        }
        if (maxRevisions < 0) {
            throw new IllegalArgumentException("maxRevisions must be non-negative");
        }

        Task task = new Task();
        task.setClient(client);
        task.setTitle(title);
        task.setDescription(description);
        task.setCategory(category);
        task.setSkillTags(skillTags == null ? new ArrayList<>() : new ArrayList<>(skillTags));
        task.setBudgetMin(budgetMin);
        task.setBudgetMax(budgetMax);
        task.setDeadline(deadline);
        task.setMaxRevisions(maxRevisions);
        task.setMilestoneBased(milestoneBased);
        task.setMilestoneTemplates(
                milestoneTemplates == null ? new ArrayList<>() : new ArrayList<>(milestoneTemplates));
        task.setAttachmentUrls(attachmentUrls == null ? new ArrayList<>() : new ArrayList<>(attachmentUrls));
        task.setRankingStrategy(rankingStrategy == null ? RankingStrategy.SCORE_WEIGHTED : rankingStrategy);
        task.setStatus(TaskStatus.OPEN);
        return task;
    }
}
