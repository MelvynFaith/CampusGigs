package com.campusgigs.repository;

import com.campusgigs.domain.Notification;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface NotificationRepository extends JpaRepository<Notification, UUID> {

    List<Notification> findByRecipientIdOrderByCreatedAtDesc(
            UUID recipientId,
            Pageable pageable);

    List<Notification> findByRecipientIdAndCreatedAtLessThanOrderByCreatedAtDesc(
            UUID recipientId,
            Instant before,
            Pageable pageable);

    long countByRecipientIdAndReadFalse(UUID recipientId);

    Optional<Notification> findByRecipientIdAndCollapseKey(
            UUID recipientId,
            String collapseKey);

    @Modifying
    @Query("UPDATE Notification n SET n.read = true "
            + "WHERE n.recipientId = :recipientId AND n.read = false")
    void markAllRead(@Param("recipientId") UUID recipientId);
}
