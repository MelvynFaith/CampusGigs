package com.campusgigs.repository;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.enums.TaskStatus;
import jakarta.persistence.LockModeType;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ContractRepository extends JpaRepository<Contract, UUID> {

    // Lock before reading anything else about the contract, so the state that is
    // checked is the state that is changed.
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT c FROM Contract c WHERE c.id = :id")
    Optional<Contract> findByIdForUpdate(@Param("id") UUID id);

    Optional<Contract> findByTask_Id(UUID taskId);

    Optional<Contract> findByAcceptedBidId(UUID acceptedBidId);

    List<Contract> findByClientId(UUID clientId);

    List<Contract> findByFreelancerId(UUID freelancerId);

    List<Contract> findByStatus(TaskStatus status);

    long countByStatusIn(Collection<TaskStatus> statuses);

    @Query("SELECT c FROM Contract c "
            + "WHERE c.status = com.campusgigs.domain.enums.TaskStatus.IN_PROGRESS "
            + "AND c.deadline < :cutoff "
            + "AND c.id NOT IN (SELECT d.contractId FROM Dispute d)")
    List<Contract> findOverdueForAutoDispute(@Param("cutoff") Instant cutoff);

    @Query("SELECT COALESCE(SUM(c.agreedAmount), 0) FROM Contract c "
            + "WHERE c.freelancer.id = :freelancerId "
            + "AND c.status IN ("
            + "com.campusgigs.domain.enums.TaskStatus.IN_PROGRESS, "
            + "com.campusgigs.domain.enums.TaskStatus.PENDING_REVIEW)")
    BigDecimal sumPendingReleaseForFreelancer(@Param("freelancerId") UUID freelancerId);

    @Query("""
            SELECT c FROM Contract c
            WHERE (:search IS NULL
                OR LOWER(c.task.title) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
            AND (:status IS NULL OR c.status = :status)
            AND (:overdue IS NULL
                OR (:overdue = true
                    AND c.deadline < :now
                    AND c.status = com.campusgigs.domain.enums.TaskStatus.IN_PROGRESS)
                OR (:overdue = false
                    AND (c.deadline >= :now
                        OR c.status <> com.campusgigs.domain.enums.TaskStatus.IN_PROGRESS)))
            """)
    Page<Contract> findAdminContracts(
            @Param("search") String search,
            @Param("status") TaskStatus status,
            @Param("overdue") Boolean overdue,
            @Param("now") Instant now,
            Pageable pageable);
}
