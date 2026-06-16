package com.campusgigs.repository;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.enums.BidStatus;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface BidRepository extends JpaRepository<Bid, UUID> {

    List<Bid> findByTaskId(UUID taskId);

    long countByTaskId(UUID taskId);

    List<Bid> findByTaskIdAndStatus(UUID taskId, BidStatus status);

    Optional<Bid> findByTaskIdAndFreelancerId(UUID taskId, UUID freelancerId);

    @Query("SELECT b FROM Bid b WHERE b.task.id = :taskId AND b.id <> :excludedBidId")
    List<Bid> findByTaskIdExcluding(
            @Param("taskId") UUID taskId,
            @Param("excludedBidId") UUID excludedBidId);
}
