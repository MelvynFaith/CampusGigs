package com.campusgigs.service.event;

import com.campusgigs.domain.ChatMessage;
import java.util.UUID;
import org.springframework.context.ApplicationEvent;

public class ChatMessageSentEvent extends ApplicationEvent {

    private final ChatMessage message;
    private final UUID taskId;
    private final String senderUsername;
    private final int attachmentCount;

    public ChatMessageSentEvent(
            Object source,
            ChatMessage message,
            UUID taskId,
            String senderUsername,
            int attachmentCount) {
        super(source);
        this.message = message;
        this.taskId = taskId;
        this.senderUsername = senderUsername;
        this.attachmentCount = attachmentCount;
    }

    public ChatMessage getMessage() {
        return message;
    }

    public UUID getTaskId() {
        return taskId;
    }

    public String getSenderUsername() {
        return senderUsername;
    }

    public int getAttachmentCount() {
        return attachmentCount;
    }
}
