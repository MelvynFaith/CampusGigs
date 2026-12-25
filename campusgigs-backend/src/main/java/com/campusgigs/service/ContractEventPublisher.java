package com.campusgigs.service;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.ChatMessage;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.service.event.BidSubmittedEvent;
import com.campusgigs.service.event.ChatMessageSentEvent;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import com.campusgigs.service.event.DisputeRaisedEvent;
import com.campusgigs.service.event.MilestoneAcceptedEvent;
import com.campusgigs.service.event.MilestoneDeliveredEvent;
import com.campusgigs.service.event.RevisionLimitReachedEvent;
import com.campusgigs.service.event.RevisionRequestedEvent;
import java.util.UUID;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

@Component
public class ContractEventPublisher {

    private static final String REVISION_LIMIT_REASON =
            "Revision limit exhausted — dispute auto-raised";

    private final ApplicationEventPublisher eventPublisher;

    public ContractEventPublisher(ApplicationEventPublisher eventPublisher) {
        this.eventPublisher = eventPublisher;
    }

    public void publishStatusChanged(
            Contract contract,
            TaskStatus oldStatus,
            TaskStatus newStatus) {
        eventPublisher.publishEvent(new ContractStatusChangedEvent(
                this,
                contract,
                oldStatus,
                newStatus));
    }

    public void publishMilestoneDelivered(Contract contract, Milestone milestone) {
        eventPublisher.publishEvent(new MilestoneDeliveredEvent(
                this,
                contract,
                milestone));
    }

    public void publishMilestoneAccepted(Contract contract, Milestone milestone) {
        eventPublisher.publishEvent(new MilestoneAcceptedEvent(
                this,
                contract,
                milestone));
    }

    public void publishRevisionRequested(Contract contract, String reason) {
        eventPublisher.publishEvent(new RevisionRequestedEvent(this, contract, reason));
    }

    public void publishDisputeRaised(Dispute dispute) {
        eventPublisher.publishEvent(new DisputeRaisedEvent(this, dispute));
    }

    public void publishBidSubmitted(Bid bid) {
        eventPublisher.publishEvent(new BidSubmittedEvent(this, bid));
    }

    public void publishChatMessageSent(
            ChatMessage message,
            UUID taskId,
            String senderUsername,
            int attachmentCount) {
        eventPublisher.publishEvent(new ChatMessageSentEvent(
                this,
                message,
                taskId,
                senderUsername,
                attachmentCount));
    }

    public void publishRevisionLimitReached(Contract contract) {
        UUID raisedByUserId = contract.getClient().getId();
        eventPublisher.publishEvent(new RevisionLimitReachedEvent(
                this,
                contract,
                raisedByUserId,
                REVISION_LIMIT_REASON));
    }
}
