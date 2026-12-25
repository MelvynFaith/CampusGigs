package com.campusgigs.repository;

import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.enums.EscrowStatus;
import jakarta.persistence.LockModeType;
import java.math.BigDecimal;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface EscrowLockRepository extends JpaRepository<EscrowLock, UUID> {

    Optional<EscrowLock> findByContractId(UUID contractId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT e FROM EscrowLock e WHERE e.contract.id = :contractId")
    Optional<EscrowLock> findByContractIdForUpdate(@Param("contractId") UUID contractId);

    List<EscrowLock> findByWalletId(UUID walletId);

    List<EscrowLock> findByStatus(EscrowStatus status);

    @Query("SELECT COALESCE(SUM(e.totalAmount - e.releasedAmount), 0) "
            + "FROM EscrowLock e WHERE e.status IN :statuses")
    BigDecimal sumRemainingAmountByStatusIn(@Param("statuses") Collection<EscrowStatus> statuses);
}
