package com.campusgigs.repository;

import com.campusgigs.domain.UserReport;
import com.campusgigs.domain.enums.ReportStatus;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserReportRepository extends JpaRepository<UserReport, UUID> {

    boolean existsByReporterIdAndReportedId(UUID reporterId, UUID reportedId);

    Page<UserReport> findByStatus(ReportStatus status, Pageable pageable);
}
