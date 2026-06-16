package com.campusgigs.repository;

import com.campusgigs.domain.ChatAttachment;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChatAttachmentRepository extends JpaRepository<ChatAttachment, UUID> {

    List<ChatAttachmentMeta> findByMessageIdIn(Collection<UUID> messageIds);

    List<ChatAttachmentMeta> findByMessageId(UUID messageId);
}
