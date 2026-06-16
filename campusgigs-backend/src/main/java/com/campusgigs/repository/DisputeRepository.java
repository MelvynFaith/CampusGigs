package com.campusgigs.repository;

import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.enums.DisputeStatus;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface DisputeRepository extends JpaRepository<Dispute, UUID> {

    List<Dispute> findByContractId(UUID contractId);

    List<Dispute> findByContractIdOrderByCreatedAtDesc(UUID contractId);

    List<Dispute> findByStatus(DisputeStatus status);

    List<Dispute> findByAssignedAdminId(UUID assignedAdminId);

    @Query("SELECT COUNT(d) > 0 FROM Dispute d "
            + "WHERE d.contractId = :contractId "
            + "AND d.status NOT IN ("
            + "com.campusgigs.domain.enums.DisputeStatus.WITHDRAWN, "
            + "com.campusgigs.domain.enums.DisputeStatus.RESOLVED_CLIENT, "
            + "com.campusgigs.domain.enums.DisputeStatus.RESOLVED_FREELANCER, "
            + "com.campusgigs.domain.enums.DisputeStatus.RESOLVED_PARTIAL)")
    boolean existsActiveDisputeByContractId(@Param("contractId") UUID contractId);

    @Query("""
            SELECT d FROM Dispute d
            WHERE (:search IS NULL
                OR LOWER(d.reason) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
            AND (:status IS NULL OR d.status = :status)
            """)
    Page<Dispute> findAdminDisputes(
            @Param("search") String search,
            @Param("status") DisputeStatus status,
            Pageable pageable);
}
