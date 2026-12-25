package com.campusgigs.domain;

import com.campusgigs.domain.enums.RankingStrategy;
import com.campusgigs.domain.enums.TaskStatus;
import io.hypersistence.utils.hibernate.type.array.ListArrayType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.UUID;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.annotations.Type;
import org.hibernate.annotations.UpdateTimestamp;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "tasks")
public class Task {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "task_id", nullable = false, updatable = false)
    private UUID id;

    @Version
    @Column(name = "version", nullable = false)
    private long version;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "client_id", nullable = false)
    private User client;

    @Column(name = "title", nullable = false, length = 200)
    private String title;

    @Column(name = "description", nullable = false, columnDefinition = "text")
    private String description;

    @Column(name = "category", nullable = false, length = 100)
    private String category;

    @Type(ListArrayType.class)
    @Column(name = "skill_tags", columnDefinition = "_text")
    private List<String> skillTags = new ArrayList<>();

    @Column(name = "budget_min", nullable = false, precision = 15, scale = 2)
    private BigDecimal budgetMin;

    @Column(name = "budget_max", nullable = false, precision = 15, scale = 2)
    private BigDecimal budgetMax;

    @Column(name = "deadline", nullable = false)
    private Instant deadline;

    @Column(name = "max_revisions", nullable = false)
    private int maxRevisions = 2;

    @Column(name = "is_milestone_based", nullable = false)
    private boolean milestoneBased;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "milestone_templates", columnDefinition = "jsonb")
    private List<MilestoneTemplateData> milestoneTemplates = new ArrayList<>();

    @Type(ListArrayType.class)
    @Column(name = "attachment_urls", columnDefinition = "_text")
    private List<String> attachmentUrls = new ArrayList<>();

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, columnDefinition = "text")
    private TaskStatus status = TaskStatus.OPEN;

    @Enumerated(EnumType.STRING)
    @Column(name = "ranking_strategy", nullable = false)
    private RankingStrategy rankingStrategy = RankingStrategy.SCORE_WEIGHTED;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public void transitionTo(TaskStatus newStatus) {
        Objects.requireNonNull(newStatus, "newStatus is required");
        if (isTerminal(status) && status == newStatus) {
            throw new IllegalStateException("Task is already in terminal status " + status);
        }
        status = newStatus;
    }

    private boolean isTerminal(TaskStatus taskStatus) {
        return taskStatus == TaskStatus.COMPLETED
                || taskStatus == TaskStatus.CANCELLED
                || taskStatus == TaskStatus.REFUNDED
                || taskStatus == TaskStatus.PARTIALLY_SETTLED;
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public User getClient() {
        return client;
    }

    public void setClient(User client) {
        this.client = client;
    }

    public String getTitle() {
        return title;
    }

    public void setTitle(String title) {
        this.title = title;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public String getCategory() {
        return category;
    }

    public void setCategory(String category) {
        this.category = category;
    }

    public List<String> getSkillTags() {
        return skillTags;
    }

    public void setSkillTags(List<String> skillTags) {
        this.skillTags = skillTags;
    }

    public BigDecimal getBudgetMin() {
        return budgetMin;
    }

    public void setBudgetMin(BigDecimal budgetMin) {
        this.budgetMin = budgetMin;
    }

    public BigDecimal getBudgetMax() {
        return budgetMax;
    }

    public void setBudgetMax(BigDecimal budgetMax) {
        this.budgetMax = budgetMax;
    }

    public Instant getDeadline() {
        return deadline;
    }

    public void setDeadline(Instant deadline) {
        this.deadline = deadline;
    }

    public int getMaxRevisions() {
        return maxRevisions;
    }

    public void setMaxRevisions(int maxRevisions) {
        this.maxRevisions = maxRevisions;
    }

    public boolean isMilestoneBased() {
        return milestoneBased;
    }

    public void setMilestoneBased(boolean milestoneBased) {
        this.milestoneBased = milestoneBased;
    }

    public List<MilestoneTemplateData> getMilestoneTemplates() {
        return milestoneTemplates;
    }

    public void setMilestoneTemplates(List<MilestoneTemplateData> milestoneTemplates) {
        this.milestoneTemplates = milestoneTemplates;
    }

    public List<String> getAttachmentUrls() {
        return attachmentUrls;
    }

    public void setAttachmentUrls(List<String> attachmentUrls) {
        this.attachmentUrls = attachmentUrls;
    }

    public TaskStatus getStatus() {
        return status;
    }

    public void setStatus(TaskStatus status) {
        this.status = status;
    }

    public RankingStrategy getRankingStrategy() {
        return rankingStrategy;
    }

    public void setRankingStrategy(RankingStrategy rankingStrategy) {
        this.rankingStrategy = rankingStrategy;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }
}
