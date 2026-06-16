package com.campusgigs.repository;

import com.campusgigs.domain.Review;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ReviewRepository extends JpaRepository<Review, UUID> {

    List<Review> findByContractId(UUID contractId);

    @Query("SELECT r FROM Review r WHERE r.reviewedUserId = :reviewedUserId")
    List<Review> findByReviewedUserId(@Param("reviewedUserId") UUID reviewedUserId);

    List<Review> findByReviewerUserId(UUID reviewerUserId);

    Optional<Review> findByContractIdAndReviewerUserId(UUID contractId, UUID reviewerUserId);
}
