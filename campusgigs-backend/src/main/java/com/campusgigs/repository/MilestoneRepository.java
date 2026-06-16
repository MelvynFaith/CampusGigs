package com.campusgigs.repository;

import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.enums.MilestoneStatus;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface MilestoneRepository extends JpaRepository<Milestone, UUID> {

    List<Milestone> findByContractIdOrderByOrderIndexAsc(UUID contractId);

    Optional<Milestone> findByContractIdAndOrderIndex(UUID contractId, int orderIndex);

    List<Milestone> findByContractIdAndStatus(UUID contractId, MilestoneStatus status);

    @Query("SELECT COUNT(m) = 0 FROM Milestone m "
            + "WHERE m.contract.id = :contractId "
            + "AND m.status <> com.campusgigs.domain.enums.MilestoneStatus.ACCEPTED")
    boolean allMilestonesAccepted(@Param("contractId") UUID contractId);
}
