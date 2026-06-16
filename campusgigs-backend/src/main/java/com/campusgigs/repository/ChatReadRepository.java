package com.campusgigs.repository;

import com.campusgigs.domain.ChatRead;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChatReadRepository extends JpaRepository<ChatRead, UUID> {

    Optional<ChatRead> findByContractIdAndUserId(UUID contractId, UUID userId);
}
