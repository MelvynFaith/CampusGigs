package com.campusgigs.repository;

import com.campusgigs.domain.ContractDeliveryAttachment;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ContractDeliveryAttachmentRepository
        extends JpaRepository<ContractDeliveryAttachment, UUID> {

    List<ContractDeliveryAttachmentMeta> findByContractIdOrderByCreatedAtAsc(
            UUID contractId);
}
