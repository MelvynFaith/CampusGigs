package com.campusgigs.repository;

import com.campusgigs.domain.AuditLog;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface AuditLogRepository extends JpaRepository<AuditLog, UUID> {

    List<AuditLog> findByEntityTypeAndEntityId(String entityType, UUID entityId);

    List<AuditLog> findByActorUserId(UUID actorUserId);

    List<AuditLog> findByAction(String action);

    @Query("""
            SELECT a FROM AuditLog a
            WHERE (:entityType IS NULL OR a.entityType = :entityType)
            AND (:search IS NULL
                OR LOWER(a.action) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%'))
                OR LOWER(a.entityType) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
            """)
    Page<AuditLog> findAdminAuditLogs(
            @Param("search") String search,
            @Param("entityType") String entityType,
            Pageable pageable);
}
