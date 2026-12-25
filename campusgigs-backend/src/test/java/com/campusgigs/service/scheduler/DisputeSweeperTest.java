package com.campusgigs.service.scheduler;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

@SpringBootTest
@ActiveProfiles("test")
class DisputeSweeperTest {

    private static final UUID CLIENT = UUID.fromString("00000000-0000-0000-0001-000000000001");
    private static final UUID FREELANCER = UUID.fromString("00000000-0000-0000-0002-000000000001");

    @Autowired
    private DisputeSweeper sweeper;

    @Autowired
    private JdbcTemplate jdbc;

    @Test
    void sweep_whenOneContractFails_stillDisputesTheOthers() {
        UUID good = overdueContract();
        UUID broken = overdueContract();
        UUID withdrawnBefore = overdueContract();
        // An active dispute on an IN_PROGRESS contract makes raising a new one fail.
        dispute(broken, "RAISED");
        dispute(withdrawnBefore, "WITHDRAWN");

        sweeper.sweepOverdueContracts();

        assertThat(status(good)).isEqualTo("AUTO_DISPUTED");
        assertThat(status(withdrawnBefore)).isEqualTo("AUTO_DISPUTED");
        assertThat(status(broken)).isEqualTo("IN_PROGRESS");
    }

    private UUID overdueContract() {
        UUID task = UUID.randomUUID();
        UUID bid = UUID.randomUUID();
        UUID contract = UUID.randomUUID();
        jdbc.update("INSERT INTO tasks (task_id, client_id, title, description, category, "
                + "budget_min, budget_max, deadline, max_revisions, status) VALUES "
                + "(?, ?, 'Overdue', 'D', 'Design', 1, 2, now() - interval '3 days', 1, 'IN_PROGRESS')",
                task, CLIENT);
        jdbc.update("INSERT INTO bids (bid_id, task_id, freelancer_id, amount, proposal, "
                + "estimated_days, status) VALUES (?, ?, ?, 1, 'P', 1, 'ACCEPTED')",
                bid, task, FREELANCER);
        jdbc.update("INSERT INTO contracts (contract_id, task_id, client_id, freelancer_id, "
                + "accepted_bid_id, agreed_amount, deadline, remaining_revisions, status) VALUES "
                + "(?, ?, ?, ?, ?, 1, now() - interval '3 days', 1, 'IN_PROGRESS')",
                contract, task, CLIENT, FREELANCER, bid);
        return contract;
    }

    private void dispute(UUID contract, String status) {
        jdbc.update("INSERT INTO disputes (contract_id, raised_by_user_id, reason, status) "
                + "VALUES (?, ?, 'Earlier', ?)", contract, CLIENT, status);
    }

    private String status(UUID contract) {
        return jdbc.queryForObject(
                "SELECT status FROM contracts WHERE contract_id = ?", String.class, contract);
    }
}
