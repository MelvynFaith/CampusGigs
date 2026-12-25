package com.campusgigs.repository;

import com.campusgigs.domain.Task;
import com.campusgigs.domain.enums.TaskStatus;
import jakarta.persistence.LockModeType;
import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TaskRepository extends JpaRepository<Task, UUID> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT t FROM Task t WHERE t.id = :id")
    Optional<Task> findByIdForUpdate(@Param("id") UUID id);

    List<Task> findByClientId(UUID clientId);

    List<Task> findByStatus(TaskStatus status);

    List<Task> findByCategory(String category);

    @EntityGraph(attributePaths = "client")
    @Query("""
        SELECT t FROM Task t
        WHERE t.status = com.campusgigs.domain.enums.TaskStatus.OPEN
          AND (:category IS NULL OR t.category = :category)
          AND (:budgetMin IS NULL OR t.budgetMax >= :budgetMin)
          AND (:budgetMax IS NULL OR t.budgetMin <= :budgetMax)
          AND (:search IS NULL
               OR LOWER(CAST(t.title AS string)) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%'))
               OR LOWER(CAST(t.description AS string)) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
        """)
    Page<Task> findOpenTasks(
        @Param("category") String category,
        @Param("budgetMin") BigDecimal budgetMin,
        @Param("budgetMax") BigDecimal budgetMax,
        @Param("search") String search,
        Pageable pageable);

    @EntityGraph(attributePaths = "client")
    @Query("""
        SELECT t FROM Task t
        WHERE (:status IS NULL OR CAST(t.status AS string) = :status)
        AND (:search IS NULL
            OR LOWER(CAST(t.title AS string)) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
        ORDER BY t.createdAt DESC
        """)
    Page<Task> findAdminTasks(
        @Param("status") String status,
        @Param("search") String search,
        Pageable pageable);
}