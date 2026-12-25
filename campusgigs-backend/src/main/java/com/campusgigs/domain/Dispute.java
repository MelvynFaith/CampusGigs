package com.campusgigs.domain;

import com.campusgigs.domain.enums.DisputeStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

@Entity
@Table(name = "disputes")
public class Dispute {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "dispute_id", nullable = false, updatable = false)
    private UUID id;

    @Version
    @Column(name = "version", nullable = false)
    private long version;

    @Column(name = "contract_id", nullable = false)
    private UUID contractId;

    @Column(name = "raised_by_user_id", nullable = false)
    private UUID raisedByUserId;

    @Column(name = "assigned_admin_id")
    private UUID assignedAdminId;

    @Column(name = "reason", nullable = false, columnDefinition = "text")
    private String reason;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, columnDefinition = "text")
    private DisputeStatus status = DisputeStatus.RAISED;

    @Column(name = "admin_notes", columnDefinition = "text")
    private String adminNotes;

    @Column(name = "freelancer_settlement_amount", precision = 15, scale = 2)
    private BigDecimal freelancerSettlementAmount;

    @Column(name = "evidence_deadline")
    private Instant evidenceDeadline;

    @Column(name = "resolved_at")
    private Instant resolvedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public void resolve(
            DisputeStatus status,
            BigDecimal freelancerSettlementAmount,
            String adminNotes) {
        this.status = status;
        this.freelancerSettlementAmount = freelancerSettlementAmount;
        this.adminNotes = adminNotes;
        this.resolvedAt = Instant.now();
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public UUID getContractId() {
        return contractId;
    }

    public void setContractId(UUID contractId) {
        this.contractId = contractId;
    }

    public UUID getRaisedByUserId() {
        return raisedByUserId;
    }

    public void setRaisedByUserId(UUID raisedByUserId) {
        this.raisedByUserId = raisedByUserId;
    }

    public UUID getAssignedAdminId() {
        return assignedAdminId;
    }

    public void setAssignedAdminId(UUID assignedAdminId) {
        this.assignedAdminId = assignedAdminId;
    }

    public String getReason() {
        return reason;
    }

    public void setReason(String reason) {
        this.reason = reason;
    }

    public DisputeStatus getStatus() {
        return status;
    }

    public void setStatus(DisputeStatus status) {
        this.status = status;
    }

    public String getAdminNotes() {
        return adminNotes;
    }

    public void setAdminNotes(String adminNotes) {
        this.adminNotes = adminNotes;
    }

    public BigDecimal getFreelancerSettlementAmount() {
        return freelancerSettlementAmount;
    }

    public void setFreelancerSettlementAmount(BigDecimal freelancerSettlementAmount) {
        this.freelancerSettlementAmount = freelancerSettlementAmount;
    }

    public Instant getEvidenceDeadline() {
        return evidenceDeadline;
    }

    public void setEvidenceDeadline(Instant evidenceDeadline) {
        this.evidenceDeadline = evidenceDeadline;
    }

    public Instant getResolvedAt() {
        return resolvedAt;
    }

    public void setResolvedAt(Instant resolvedAt) {
        this.resolvedAt = resolvedAt;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }
}
