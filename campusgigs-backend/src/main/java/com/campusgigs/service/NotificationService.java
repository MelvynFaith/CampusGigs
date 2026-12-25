package com.campusgigs.service;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.Notification;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.enums.NotificationType;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.dto.response.NotificationResponse;
import com.campusgigs.exception.ForbiddenException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.NotificationRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class NotificationService {

    private static final int DEFAULT_PAGE_SIZE = 30;
    private static final int MAX_PAGE_SIZE = 100;
    private static final int PREVIEW_LENGTH = 80;

    private final NotificationRepository notificationRepository;
    private final ContractRepository contractRepository;
    private final SseEmitterService sseEmitterService;
    private final ResourceAccessPolicy authProxy;

    public NotificationService(
            NotificationRepository notificationRepository,
            ContractRepository contractRepository,
            SseEmitterService sseEmitterService,
            ResourceAccessPolicy authProxy) {
        this.notificationRepository = notificationRepository;
        this.contractRepository = contractRepository;
        this.sseEmitterService = sseEmitterService;
        this.authProxy = authProxy;
    }

    // ---- feed (current user) ----

    @Transactional(readOnly = true)
    public List<NotificationResponse> getNotifications(Instant before, Integer size) {
        UUID userId = authProxy.currentUserId();
        Pageable pageable = PageRequest.of(0, normalizeSize(size));
        List<Notification> notifications = (before == null)
                ? notificationRepository
                        .findByRecipientIdOrderByCreatedAtDesc(userId, pageable)
                : notificationRepository
                        .findByRecipientIdAndCreatedAtLessThanOrderByCreatedAtDesc(
                                userId, before, pageable);
        return notifications.stream()
                .map(NotificationResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public long unreadCount() {
        return notificationRepository.countByRecipientIdAndReadFalse(
                authProxy.currentUserId());
    }

    @Transactional
    public void markRead(UUID notificationId) {
        UUID userId = authProxy.currentUserId();
        Notification notification = notificationRepository.findById(notificationId)
                .orElseThrow(() -> new ResourceNotFoundException("Notification not found"));
        if (!notification.getRecipientId().equals(userId)) {
            throw new ForbiddenException("Notification does not belong to user");
        }
        if (!notification.isRead()) {
            notification.setRead(true);
            notificationRepository.save(notification);
        }
    }

    @Transactional
    public void markAllRead() {
        notificationRepository.markAllRead(authProxy.currentUserId());
    }

    // ---- creation (called by listeners) ----

    @Transactional
    public void notifyBidSubmitted(Bid bid) {
        Task task = bid.getTask();
        UUID recipientId = task.getClient().getId();
        if (recipientId.equals(bid.getFreelancer().getId())) {
            return;
        }
        create(
                recipientId,
                NotificationType.BID_PLACED,
                "New bid received",
                bid.getFreelancer().getUsername()
                        + " placed a bid of $" + bid.getAmount()
                        + " on \"" + task.getTitle() + "\".",
                "TASK",
                task.getId(),
                task.getId(),
                null);
    }

    @Transactional
    public void notifyContractStatusChanged(
            Contract contract,
            TaskStatus oldStatus,
            TaskStatus newStatus) {
        if (newStatus == oldStatus || newStatus == TaskStatus.OPEN) {
            return;
        }
        // Going back to work has its own message, see notifyRevisionRequested and
        // notifyMilestoneAccepted. "Contract started" would be wrong here.
        if (newStatus == TaskStatus.IN_PROGRESS && oldStatus != TaskStatus.OPEN) {
            return;
        }
        Task task = contract.getTask();
        notifyContractParty(contract, task, newStatus, true);
        notifyContractParty(contract, task, newStatus, false);
    }

    private void notifyContractParty(
            Contract contract,
            Task task,
            TaskStatus newStatus,
            boolean recipientIsClient) {
        UUID recipientId = recipientIsClient
                ? contract.getClient().getId()
                : contract.getFreelancer().getId();
        Copy copy = contractCopy(newStatus, recipientIsClient, task.getTitle());
        create(
                recipientId,
                NotificationType.CONTRACT_STATUS_CHANGED,
                copy.title(),
                copy.body(),
                "CONTRACT",
                contract.getId(),
                task.getId(),
                null);
    }

    @Transactional
    public void notifyRevisionRequested(Contract contract, String reason) {
        Task task = contract.getTask();
        create(
                contract.getFreelancer().getId(),
                NotificationType.CONTRACT_STATUS_CHANGED,
                "Revision requested",
                "Changes requested on \"" + task.getTitle() + "\": " + reason,
                "CONTRACT",
                contract.getId(),
                task.getId(),
                null);
    }

    @Transactional
    public void notifyMilestoneDelivered(Contract contract, Milestone milestone) {
        Task task = contract.getTask();
        create(
                contract.getClient().getId(),
                NotificationType.CONTRACT_STATUS_CHANGED,
                "Milestone ready for review",
                "\"" + milestone.getTitle() + "\" was delivered on \""
                        + task.getTitle() + "\". Review and approve it.",
                "CONTRACT",
                contract.getId(),
                task.getId(),
                null);
    }

    @Transactional
    public void notifyMilestoneAccepted(Contract contract, Milestone milestone) {
        Task task = contract.getTask();
        create(
                contract.getFreelancer().getId(),
                NotificationType.MILESTONE_ACCEPTED,
                "Milestone accepted",
                "The client accepted a milestone on \"" + task.getTitle()
                        + "\" and the linked funds were released.",
                "CONTRACT",
                contract.getId(),
                task.getId(),
                null);
    }

    @Transactional
    public void notifyDisputeRaised(Dispute dispute) {
        Contract contract = contractRepository.findById(dispute.getContractId())
                .orElse(null);
        if (contract == null) {
            return;
        }
        Task task = contract.getTask();
        UUID raiserId = dispute.getRaisedByUserId();
        for (UUID participantId : List.of(
                contract.getClient().getId(),
                contract.getFreelancer().getId())) {
            if (participantId.equals(raiserId)) {
                continue;
            }
            create(
                    participantId,
                    NotificationType.DISPUTE_RAISED,
                    "Dispute opened",
                    "A dispute was opened on your contract for \""
                            + task.getTitle() + "\".",
                    "DISPUTE",
                    dispute.getId(),
                    task.getId(),
                    null);
        }
    }

    @Transactional
    public void notifyChatMessage(
            Contract contract,
            UUID senderId,
            String senderUsername,
            String body,
            int attachmentCount) {
        Task task = contract.getTask();
        UUID recipientId = senderId.equals(contract.getClient().getId())
                ? contract.getFreelancer().getId()
                : contract.getClient().getId();
        upsertCollapsed(
                recipientId,
                NotificationType.CHAT_MESSAGE,
                senderUsername,
                preview(body, attachmentCount),
                "CHAT",
                contract.getId(),
                task.getId(),
                "chat:" + contract.getId());
    }

    // ---- internals ----

    private void create(
            UUID recipientId,
            NotificationType type,
            String title,
            String body,
            String referenceType,
            UUID referenceId,
            UUID taskId,
            String collapseKey) {
        Notification notification = new Notification();
        notification.setRecipientId(recipientId);
        notification.setType(type);
        notification.setTitle(title);
        notification.setBody(body);
        notification.setReferenceType(referenceType);
        notification.setReferenceId(referenceId);
        notification.setTaskId(taskId);
        notification.setCollapseKey(collapseKey);
        notification.setRead(false);
        Notification saved = notificationRepository.save(notification);
        push(saved);
    }

    private void upsertCollapsed(
            UUID recipientId,
            NotificationType type,
            String title,
            String body,
            String referenceType,
            UUID referenceId,
            UUID taskId,
            String collapseKey) {
        Notification notification = notificationRepository
                .findByRecipientIdAndCollapseKey(recipientId, collapseKey)
                .orElseGet(Notification::new);
        notification.setRecipientId(recipientId);
        notification.setType(type);
        notification.setTitle(title);
        notification.setBody(body);
        notification.setReferenceType(referenceType);
        notification.setReferenceId(referenceId);
        notification.setTaskId(taskId);
        notification.setCollapseKey(collapseKey);
        notification.setRead(false);
        Notification saved = notificationRepository.save(notification);
        push(saved);
    }

    private void push(Notification notification) {
        sseEmitterService.sendNotificationEvent(
                notification.getRecipientId(),
                NotificationResponse.from(notification));
    }

    private String preview(String body, int attachmentCount) {
        if (body == null || body.isBlank()) {
            return attachmentCount > 0 ? "Sent an attachment" : "Sent a message";
        }
        String trimmed = body.strip();
        if (trimmed.length() <= PREVIEW_LENGTH) {
            return trimmed;
        }
        return trimmed.substring(0, PREVIEW_LENGTH) + "…";
    }

    private int normalizeSize(Integer size) {
        if (size == null || size <= 0) {
            return DEFAULT_PAGE_SIZE;
        }
        return Math.min(size, MAX_PAGE_SIZE);
    }

    private Copy contractCopy(
            TaskStatus newStatus,
            boolean recipientIsClient,
            String taskTitle) {
        String quoted = "\"" + taskTitle + "\"";
        return switch (newStatus) {
            case IN_PROGRESS -> new Copy(
                    "Contract started",
                    "Work has started on " + quoted + ".");
            case PENDING_REVIEW -> recipientIsClient
                    ? new Copy(
                            "Delivery ready for review",
                            "The freelancer submitted work on " + quoted
                                    + ". Review and approve it.")
                    : new Copy(
                            "Delivery submitted",
                            "Your delivery for " + quoted
                                    + " is awaiting client review.");
            case COMPLETED -> new Copy(
                    "Contract completed",
                    quoted + " is complete and payment has been released.");
            case DISPUTED, AUTO_DISPUTED -> new Copy(
                    "Contract disputed",
                    "A dispute was opened on " + quoted + ".");
            case CANCELLED -> new Copy(
                    "Contract cancelled",
                    quoted + " was cancelled.");
            case REFUNDED -> new Copy(
                    "Refund issued",
                    "Funds for " + quoted + " were refunded to the client.");
            case PARTIALLY_SETTLED -> new Copy(
                    "Dispute settled",
                    quoted + " was partially settled by an admin.");
            default -> new Copy(
                    "Contract updated",
                    quoted + " status changed to " + newStatus + ".");
        };
    }

    private record Copy(String title, String body) {
    }
}
