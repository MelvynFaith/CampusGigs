package com.campusgigs.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import tools.jackson.databind.JsonNode;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** A contract with two milestones (50/50), reviewed one at a time. */
class MilestoneFlowTest extends ControllerIntegrationTest {

    private String client;
    private String freelancer;
    private String contractId;

    @BeforeEach
    void createTwoMilestoneContract() throws Exception {
        client = loginAs(CLIENT_EMAIL);
        freelancer = loginAs(FREELANCER_EMAIL);
        contractId = createMilestoneContract(client, freelancer).path("id").asString();
        UUID id = UUID.fromString(contractId);
        jdbcTemplate.update("UPDATE milestones SET percentage = 50 WHERE contract_id = ?", id);
        jdbcTemplate.update(
                "INSERT INTO milestones (contract_id, order_index, title, percentage, status) "
                        + "VALUES (?, 2, 'Second delivery', 50, 'PENDING')", id);
    }

    @Test
    void requestRevision_whileLaterMilestonePending_reopensDeliveredMilestone() throws Exception {
        deliver();

        JsonNode contract = act(put(url("/revision"))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"reason\": \"Use the new logo\"}"));

        assertThat(contract.path("status").asString()).isEqualTo("IN_PROGRESS");
        assertThat(milestoneStatus(1)).isEqualTo("REVISION_REQUESTED");
        assertThat(jdbcTemplate.queryForObject(
                "SELECT body FROM notifications WHERE recipient_id = ? "
                        + "AND title = 'Revision requested' ORDER BY created_at DESC LIMIT 1",
                String.class, FREELANCER_ID)).contains("Use the new logo");
    }

    @Test
    void deliver_whileLaterMilestonePending_tellsTheClient() throws Exception {
        deliver();

        assertThat(jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM notifications WHERE recipient_id = ? "
                        + "AND reference_id = ? AND title = 'Milestone ready for review'",
                Integer.class, CLIENT_ID, UUID.fromString(contractId))).isEqualTo(1);
    }

    @Test
    void acceptOneByOne_whenAllDelivered_staysInReviewThenPaysInFull() throws Exception {
        BigDecimal before = freelancerBalance();
        deliver();
        deliver();

        JsonNode halfway = act(put(url("/accept")));
        assertThat(halfway.path("status").asString()).isEqualTo("PENDING_REVIEW");
        assertThat(halfway.path("escrowReleased").decimalValue()).isEqualByComparingTo("50000");
        assertThat(act(put(url("/accept"))).path("status").asString()).isEqualTo("COMPLETED");

        assertThat(freelancerBalance().subtract(before)).isEqualByComparingTo("100000");
    }

    @Test
    void dispute_whileLaterMilestonePending_canBeRaisedAndWithdrawn() throws Exception {
        MockHttpServletRequestBuilder raise = post("/api/v1/disputes")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"contractId\": \"%s\", \"reason\": \"Not as agreed\"}"
                        .formatted(contractId));
        mockMvc.perform(raise.header("Authorization", bearer(client)))
                .andExpect(status().isBadRequest());

        deliver();
        String disputeId = act(raise).path("id").asString();
        assertThat(contractStatus()).isEqualTo("DISPUTED");

        act(put("/api/v1/disputes/" + disputeId + "/withdraw"));
        assertThat(contractStatus()).isEqualTo("IN_PROGRESS");
    }

    private void deliver() throws Exception {
        mockMvc.perform(multipart(HttpMethod.PUT, url("/deliver"))
                .param("notes", "Done")
                .header("Authorization", bearer(freelancer)))
                .andExpect(status().isOk());
    }

    private JsonNode act(MockHttpServletRequestBuilder request) throws Exception {
        return read(mockMvc.perform(request.header("Authorization", bearer(client)))
                .andExpect(status().is2xxSuccessful())
                .andReturn()).path("data");
    }

    private String url(String action) {
        return "/api/v1/contracts/" + contractId + action;
    }

    private String contractStatus() {
        return jdbcTemplate.queryForObject(
                "SELECT status FROM contracts WHERE contract_id = ?",
                String.class, UUID.fromString(contractId));
    }

    private String milestoneStatus(int orderIndex) {
        return jdbcTemplate.queryForObject(
                "SELECT status FROM milestones WHERE contract_id = ? AND order_index = ?",
                String.class, UUID.fromString(contractId), orderIndex);
    }

    private BigDecimal freelancerBalance() {
        return jdbcTemplate.queryForObject(
                "SELECT balance FROM wallets WHERE user_id = ?", BigDecimal.class, FREELANCER_ID);
    }
}
