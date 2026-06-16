package com.campusgigs.service.event.listeners;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.ChatMessage;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.Milestone;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.service.SseEmitterService;
import com.campusgigs.service.event.BidSubmittedEvent;
import com.campusgigs.service.event.ChatMessageSentEvent;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import com.campusgigs.service.event.DisputeRaisedEvent;
import com.campusgigs.service.event.MilestoneAcceptedEvent;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class NotificationListener {

    private final SseEmitterService sseEmitterService;
    private final ContractRepository contractRepository;

    public NotificationListener(SseEmitterService sseEmitterService) {
        this(sseEmitterService, null);
    }

    @Autowired
    public NotificationListener(
            SseEmitterService sseEmitterService,
            ContractRepository contractRepository) {
        this.sseEmitterService = sseEmitterService;
        this.contractRepository = contractRepository;
    }

    @EventListener
    public void onContractStatusChanged(ContractStatusChangedEvent event) {
        Contract contract = event.getContract();
        sseEmitterService.sendTaskStatusEvent(
                contract.getTask().getId(),
                Map.of(
                        "taskId", contract.getTask().getId(),
                        "contractId", contract.getId(),
                        "oldStatus", event.getOldStatus(),
                        "newStatus", event.getNewStatus()));
    }

    @EventListener
    public void onBidSubmitted(BidSubmittedEvent event) {
        Bid bid = event.getBid();
        sseEmitterService.sendBidEvent(
                bid.getTask().getId(),
                Map.of(
                        "taskId", bid.getTask().getId(),
                        "bidId", bid.getId(),
                        "freelancerId", bid.getFreelancer().getId(),
                        "status", bid.getStatus()));
    }

    @EventListener
    public void onDisputeRaised(DisputeRaisedEvent event) {
        Dispute dispute = event.getDispute();
        UUID taskId = disputeTaskId(dispute);
        if (taskId != null) {
            sseEmitterService.sendDisputeEvent(
                    taskId,
                    Map.of(
                            "disputeId", dispute.getId(),
                            "contractId", dispute.getContractId(),
                            "status", dispute.getStatus()));
        }
    }

    @EventListener
    public void onMilestoneAccepted(MilestoneAcceptedEvent event) {
        Milestone milestone = event.getMilestone();
        sseEmitterService.sendMilestoneEvent(
                event.getContract().getTask().getId(),
                Map.of(
                        "taskId", event.getContract().getTask().getId(),
                        "contractId", event.getContract().getId(),
                        "milestoneId", milestone.getId(),
                        "status", milestone.getStatus()));
    }

    @EventListener
    public void onChatMessageSent(ChatMessageSentEvent event) {
        ChatMessage message = event.getMessage();
        // body may be null (attachment-only message), so a null-tolerant map.
        Map<String, Object> payload = new HashMap<>();
        payload.put("messageId", message.getId());
        payload.put("contractId", message.getContractId());
        payload.put("senderId", message.getSenderId());
        payload.put("senderUsername", event.getSenderUsername());
        payload.put("body", message.getBody());
        payload.put("attachmentCount", event.getAttachmentCount());
        payload.put("createdAt", message.getCreatedAt());
        sseEmitterService.sendChatEvent(event.getTaskId(), payload);
    }

    private UUID disputeTaskId(Dispute dispute) {
        if (contractRepository == null) {
            return null;
        }
        return contractRepository.findById(dispute.getContractId())
                .map(contract -> contract.getTask().getId())
                .orElse(null);
    }
}
