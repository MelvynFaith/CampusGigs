package com.campusgigs.domain;

import com.campusgigs.domain.enums.TaskStatus;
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
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Objects;
import java.util.UUID;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

@Entity
@Table(name = "contracts")
public class Contract {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "contract_id", nullable = false, updatable = false)
    private UUID id;

    @Version
    @Column(name = "version", nullable = false)
    private long version;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "task_id", nullable = false, unique = true)
    private Task task;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "client_id", nullable = false)
    private User client;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "freelancer_id", nullable = false)
    private User freelancer;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "accepted_bid_id", nullable = false, unique = true)
    private Bid acceptedBid;

    @Column(name = "agreed_amount", nullable = false, precision = 15, scale = 2)
    private BigDecimal agreedAmount;

    @Column(name = "deadline", nullable = false)
    private Instant deadline;

    @Column(name = "remaining_revisions", nullable = false)
    private int remainingRevisions;

    @Column(name = "is_milestone_based", nullable = false)
    private boolean milestoneBased;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false)
    private TaskStatus status = TaskStatus.IN_PROGRESS;

    @Column(name = "delivery_notes", columnDefinition = "text")
    private String deliveryNotes;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public void transitionTo(TaskStatus newStatus) {
        Objects.requireNonNull(newStatus, "newStatus is required");
        if (newStatus == TaskStatus.OPEN || newStatus == TaskStatus.CANCELLED) {
            throw new IllegalStateException("Contract cannot transition to " + newStatus);
        }
        status = newStatus;
    }

    public void decrementRevisions() {
        if (remainingRevisions <= 0) {
            throw new IllegalStateException("No revisions remaining");
        }
        remainingRevisions--;
    }

    public boolean hasRevisionsRemaining() {
        return remainingRevisions > 0;
    }

    public boolean isOverdueBy48Hours() {
        return deadline.isBefore(Instant.now().minusSeconds(48 * 3600));
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public Task getTask() {
        return task;
    }

    public void setTask(Task task) {
        this.task = task;
    }

    public User getClient() {
        return client;
    }

    public void setClient(User client) {
        this.client = client;
    }

    public User getFreelancer() {
        return freelancer;
    }

    public void setFreelancer(User freelancer) {
        this.freelancer = freelancer;
    }

    public Bid getAcceptedBid() {
        return acceptedBid;
    }

    public void setAcceptedBid(Bid acceptedBid) {
        this.acceptedBid = acceptedBid;
    }

    public BigDecimal getAgreedAmount() {
        return agreedAmount;
    }

    public void setAgreedAmount(BigDecimal agreedAmount) {
        this.agreedAmount = agreedAmount;
    }

    public Instant getDeadline() {
        return deadline;
    }

    public void setDeadline(Instant deadline) {
        this.deadline = deadline;
    }

    public int getRemainingRevisions() {
        return remainingRevisions;
    }

    public void setRemainingRevisions(int remainingRevisions) {
        this.remainingRevisions = remainingRevisions;
    }

    public boolean isMilestoneBased() {
        return milestoneBased;
    }

    public void setMilestoneBased(boolean milestoneBased) {
        this.milestoneBased = milestoneBased;
    }

    public TaskStatus getStatus() {
        return status;
    }

    public void setStatus(TaskStatus status) {
        this.status = status;
    }

    public String getDeliveryNotes() {
        return deliveryNotes;
    }

    public void setDeliveryNotes(String deliveryNotes) {
        this.deliveryNotes = deliveryNotes;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }
}
