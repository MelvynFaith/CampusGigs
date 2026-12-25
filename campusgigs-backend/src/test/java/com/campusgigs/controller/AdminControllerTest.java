package com.campusgigs.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class AdminControllerTest extends ControllerIntegrationTest {

    private String admin;
    private String client;
    private String freelancer;

    @BeforeEach
    void login() throws Exception {
        admin = bearer(loginAs(ADMIN_EMAIL));
        client = loginAs(CLIENT_EMAIL);
        freelancer = loginAs(FREELANCER_EMAIL);
    }

    @Test
    void removeTask_whenContractActive_refundsEscrow() throws Exception {
        JsonNode contract = createContract(client, freelancer);
        assertThat(lockedBalance()).isEqualByComparingTo("100000");

        mockMvc.perform(put("/api/v1/admin/tasks/{id}/remove", contract.path("taskId").asText())
                .header("Authorization", admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("CANCELLED"));

        assertThat(lockedBalance()).isEqualByComparingTo("0");
        assertThat(column("status", "contracts", contract.path("id").asText())).isEqualTo("REFUNDED");
    }

    @Test
    void removeTask_whenOpen_voidsItsBids() throws Exception {
        UUID taskId = createTask(client);
        UUID bidId = submitBid(freelancer, taskId);

        mockMvc.perform(put("/api/v1/admin/tasks/{id}/remove", taskId)
                .header("Authorization", admin))
                .andExpect(status().isOk());

        assertThat(jdbcTemplate.queryForObject(
                "SELECT status FROM bids WHERE bid_id = ?", String.class, bidId)).isEqualTo("VOID");
    }

    @Test
    void manualRefund_whenContractCompleted_isRejected() throws Exception {
        UUID contractId = createCompletedContract(client, freelancer);

        mockMvc.perform(post("/api/v1/admin/contracts/{id}/refund", contractId)
                .header("Authorization", admin))
                .andExpect(status().isBadRequest());

        assertThat(column("status", "contracts", contractId.toString())).isEqualTo("COMPLETED");
    }

    @Test
    void manualRefund_whenDisputed_refundsAndClosesDispute() throws Exception {
        UUID disputeId = createDispute(client, freelancer);
        String contractId = jdbcTemplate.queryForObject(
                "SELECT contract_id FROM disputes WHERE dispute_id = ?", String.class, disputeId);

        mockMvc.perform(post("/api/v1/admin/contracts/{id}/refund", contractId)
                .header("Authorization", admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("REFUNDED"));

        assertThat(lockedBalance()).isEqualByComparingTo("0");
        assertThat(column("status", "disputes", contractId)).isEqualTo("RESOLVED_CLIENT");
    }

    @Test
    void everyList_whenAdminRequests_loads() throws Exception {
        createDispute(client, freelancer);
        for (String list : new String[] {
            "overview", "users", "tasks", "contracts", "disputes", "audit-logs", "reports"}) {
            mockMvc.perform(get("/api/v1/admin/" + list).header("Authorization", admin))
                    .andExpect(status().isOk());
        }
    }

    @Test
    void everyList_whenClientRequests_isForbidden() throws Exception {
        for (String list : new String[] {
            "overview", "users", "tasks", "contracts", "disputes", "audit-logs", "reports"}) {
            mockMvc.perform(get("/api/v1/admin/" + list).header("Authorization", bearer(client)))
                    .andExpect(status().isForbidden());
        }
    }

    private String column(String column, String table, String contractId) {
        return jdbcTemplate.queryForObject(
                "SELECT " + column + " FROM " + table + " WHERE contract_id = ?",
                String.class, UUID.fromString(contractId));
    }

    private BigDecimal lockedBalance() {
        return jdbcTemplate.queryForObject(
                "SELECT locked_balance FROM wallets WHERE user_id = ?", BigDecimal.class, CLIENT_ID);
    }
}
