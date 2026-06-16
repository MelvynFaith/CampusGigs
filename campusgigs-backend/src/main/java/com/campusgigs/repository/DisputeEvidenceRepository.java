package com.campusgigs.repository;

import com.campusgigs.domain.DisputeEvidence;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DisputeEvidenceRepository extends JpaRepository<DisputeEvidence, UUID> {

    List<DisputeEvidence> findByDisputeIdOrderBySubmittedAtAsc(UUID disputeId);
}
