package com.campusgigs.repository;

import com.campusgigs.domain.DisputeEvidenceAttachment;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DisputeEvidenceAttachmentRepository
        extends JpaRepository<DisputeEvidenceAttachment, UUID> {

    List<DisputeEvidenceAttachmentMeta> findByEvidenceIdIn(Collection<UUID> evidenceIds);

    List<DisputeEvidenceAttachmentMeta> findByEvidenceId(UUID evidenceId);
}
