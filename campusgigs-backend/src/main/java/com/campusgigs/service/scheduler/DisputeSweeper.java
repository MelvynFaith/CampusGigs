package com.campusgigs.service.scheduler;

import com.campusgigs.domain.Contract;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.service.DisputeService;
import java.time.Instant;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class DisputeSweeper {

    private static final Logger log = LoggerFactory.getLogger(DisputeSweeper.class);
    private static final long AUTO_DISPUTE_SECONDS = 48L * 3600L;

    private final ContractRepository contractRepository;
    private final DisputeService disputeService;

    public DisputeSweeper(
            ContractRepository contractRepository,
            DisputeService disputeService) {
        this.contractRepository = contractRepository;
        this.disputeService = disputeService;
    }

    // Not transactional on purpose: each dispute commits on its own, so one bad
    // contract cannot undo the rest.
    @Scheduled(cron = "0 0 * * * *")
    public void sweepOverdueContracts() {
        Instant cutoff = Instant.now().minusSeconds(AUTO_DISPUTE_SECONDS);
        List<Contract> overdueContracts =
                contractRepository.findOverdueForAutoDispute(cutoff);

        log.info("DisputeSweeper: found {} overdue contracts", overdueContracts.size());

        for (Contract contract : overdueContracts) {
            try {
                disputeService.raiseDispute(
                        contract.getId(),
                        DisputeService.SYSTEM_ADMIN_UUID,
                        "Auto-raised: deadline exceeded by 48 hours. Contract deadline was: "
                                + contract.getDeadline());
                log.info(
                        "DisputeSweeper: auto-disputed contract {}",
                        contract.getId());
            } catch (RuntimeException exception) {
                log.error(
                        "DisputeSweeper: failed to auto-dispute contract {}: {}",
                        contract.getId(),
                        exception.getMessage(),
                        exception);
            }
        }
    }
}
