package com.campusgigs.service.event.listeners;

import com.campusgigs.domain.AuditLog;
import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.Milestone;
import com.campusgigs.repository.AuditLogRepository;
import com.campusgigs.service.event.BidSubmittedEvent;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import com.campusgigs.service.event.DisputeRaisedEvent;
import com.campusgigs.service.event.MilestoneAcceptedEvent;
import com.campusgigs.service.event.RevisionLimitReachedEvent;
import java.util.Map;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class AuditListener {

    private final AuditLogRepository auditLogRepository;

    public AuditListener(AuditLogRepository auditLogRepository) {
        this.auditLogRepository = auditLogRepository;
    }

    @EventListener
    public void onContractStatusChanged(ContractStatusChangedEvent event) {
        Contract contract = event.getContract();
        save(
                contract.getClient().getId(),
                "CONTRACT",
                contract.getId(),
                "CONTRACT_STATUS_CHANGED",
                Map.of(
                        "oldStatus", event.getOldStatus(),
                        "newStatus", event.getNewStatus(),
                        "taskId", contract.getTask().getId()));
    }

    @EventListener
    public void onMilestoneAccepted(MilestoneAcceptedEvent event) {
        Milestone milestone = event.getMilestone();
        save(
                event.getContract().getClient().getId(),
                "MILESTONE",
                milestone.getId(),
                "MILESTONE_ACCEPTED",
                Map.of(
                        "contractId", event.getContract().getId(),
                        "taskId", event.getContract().getTask().getId()));
    }

    @EventListener
    public void onDisputeRaised(DisputeRaisedEvent event) {
        Dispute dispute = event.getDispute();
        save(
                dispute.getRaisedByUserId(),
                "DISPUTE",
                dispute.getId(),
                "DISPUTE_RAISED",
                Map.of(
                        "contractId", dispute.getContractId(),
                        "status", dispute.getStatus()));
    }

    @EventListener
    public void onBidSubmitted(BidSubmittedEvent event) {
        Bid bid = event.getBid();
        save(
                bid.getFreelancer().getId(),
                "BID",
                bid.getId(),
                "BID_SUBMITTED",
                Map.of(
                        "taskId", bid.getTask().getId(),
                        "amount", bid.getAmount()));
    }

    @EventListener
    public void onRevisionLimitReached(RevisionLimitReachedEvent event) {
        save(
                event.getRaisedByUserId(),
                "CONTRACT",
                event.getContract().getId(),
                "REVISION_LIMIT_REACHED",
                Map.of(
                        "taskId", event.getContract().getTask().getId(),
                        "reason", event.getReason()));
    }

    private void save(
            java.util.UUID actorUserId,
            String entityType,
            java.util.UUID entityId,
            String action,
            Map<String, Object> details) {
        AuditLog auditLog = new AuditLog();
        auditLog.setActorUserId(actorUserId);
        auditLog.setEntityType(entityType);
        auditLog.setEntityId(entityId);
        auditLog.setAction(action);
        auditLog.setDetails(details);
        auditLogRepository.save(auditLog);
    }
}
