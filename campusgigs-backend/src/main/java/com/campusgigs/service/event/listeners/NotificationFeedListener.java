package com.campusgigs.service.event.listeners;

import com.campusgigs.domain.ChatMessage;
import com.campusgigs.domain.Contract;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.service.NotificationService;
import com.campusgigs.service.event.BidSubmittedEvent;
import com.campusgigs.service.event.ChatMessageSentEvent;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import com.campusgigs.service.event.DisputeRaisedEvent;
import com.campusgigs.service.event.MilestoneAcceptedEvent;
import com.campusgigs.service.event.MilestoneDeliveredEvent;
import com.campusgigs.service.event.RevisionRequestedEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

/**
 * Persists per-user notification-feed entries (and pushes them over the
 * per-user SSE channel) for the events that the user cares about. Kept
 * separate from {@link NotificationListener}, which only fans out ephemeral
 * per-task SSE events.
 */
@Component
public class NotificationFeedListener {

    private final NotificationService notificationService;
    private final ContractRepository contractRepository;

    public NotificationFeedListener(
            NotificationService notificationService,
            ContractRepository contractRepository) {
        this.notificationService = notificationService;
        this.contractRepository = contractRepository;
    }

    @EventListener
    public void onBidSubmitted(BidSubmittedEvent event) {
        notificationService.notifyBidSubmitted(event.getBid());
    }

    @EventListener
    public void onContractStatusChanged(ContractStatusChangedEvent event) {
        notificationService.notifyContractStatusChanged(
                event.getContract(),
                event.getOldStatus(),
                event.getNewStatus());
    }

    @EventListener
    public void onRevisionRequested(RevisionRequestedEvent event) {
        notificationService.notifyRevisionRequested(event.getContract(), event.getReason());
    }

    @EventListener
    public void onMilestoneDelivered(MilestoneDeliveredEvent event) {
        notificationService.notifyMilestoneDelivered(
                event.getContract(),
                event.getMilestone());
    }

    @EventListener
    public void onMilestoneAccepted(MilestoneAcceptedEvent event) {
        notificationService.notifyMilestoneAccepted(
                event.getContract(),
                event.getMilestone());
    }

    @EventListener
    public void onDisputeRaised(DisputeRaisedEvent event) {
        notificationService.notifyDisputeRaised(event.getDispute());
    }

    @EventListener
    public void onChatMessageSent(ChatMessageSentEvent event) {
        ChatMessage message = event.getMessage();
        Contract contract = contractRepository.findById(message.getContractId())
                .orElse(null);
        if (contract == null) {
            return;
        }
        notificationService.notifyChatMessage(
                contract,
                message.getSenderId(),
                event.getSenderUsername(),
                message.getBody(),
                event.getAttachmentCount());
    }
}
