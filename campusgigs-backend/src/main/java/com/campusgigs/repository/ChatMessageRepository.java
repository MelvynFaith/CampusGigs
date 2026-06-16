package com.campusgigs.repository;

import com.campusgigs.domain.ChatMessage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ChatMessageRepository extends JpaRepository<ChatMessage, UUID> {

    List<ChatMessage> findByContractIdOrderByCreatedAtDesc(
            UUID contractId,
            Pageable pageable);

    List<ChatMessage> findByContractIdAndCreatedAtLessThanOrderByCreatedAtDesc(
            UUID contractId,
            Instant before,
            Pageable pageable);

    @Query("SELECT COUNT(m) FROM ChatMessage m "
            + "WHERE m.contractId = :contractId "
            + "AND m.senderId <> :userId "
            + "AND m.createdAt > :since")
    long countUnread(
            @Param("contractId") UUID contractId,
            @Param("userId") UUID userId,
            @Param("since") Instant since);
}
