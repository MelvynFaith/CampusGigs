package com.campusgigs.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;

class ContractControllerTest extends ControllerIntegrationTest {

    @Test
    void getContract_whenParticipantRequests_returnsContract() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createContract(clientToken, freelancerToken).path("id")
                .traverse(objectMapper).readValueAs(UUID.class);

        mockMvc.perform(get("/api/v1/contracts/{contractId}", contractId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.id").value(contractId.toString()));
    }

    @Test
    void getContract_whenMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/contracts/{contractId}", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    void markDelivered_whenFreelancerOwnsContract_returnsPendingReview()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createContract(clientToken, freelancerToken).path("id")
                .traverse(objectMapper).readValueAs(UUID.class);

        mockMvc.perform(multipart(
                HttpMethod.PUT, "/api/v1/contracts/{contractId}/deliver", contractId)
                .param("notes", "Ready for review")
                .header("Authorization", bearer(freelancerToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("PENDING_REVIEW"));
    }

    @Test
    void markDelivered_whenClientCalls_returnsForbidden() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createContract(clientToken, freelancerToken).path("id")
                .traverse(objectMapper).readValueAs(UUID.class);

        mockMvc.perform(multipart(
                HttpMethod.PUT, "/api/v1/contracts/{contractId}/deliver", contractId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.errorCode").value("ACCESS_DENIED"));
    }

    @Test
    void acceptDelivery_whenPendingReview_returnsCompleted() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createPendingReviewContract(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/contracts/{contractId}/accept", contractId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("COMPLETED"));
    }

    @Test
    void acceptDelivery_whenInProgress_returnsBadRequest() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createContract(clientToken, freelancerToken).path("id")
                .traverse(objectMapper).readValueAs(UUID.class);

        mockMvc.perform(put("/api/v1/contracts/{contractId}/accept", contractId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("INVALID_STATE_TRANSITION"));
    }

    @Test
    void requestRevision_whenPendingReview_returnsInProgress() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createPendingReviewContract(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/contracts/{contractId}/revision", contractId)
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "reason": "Please adjust the layout."
                        }
                        """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("IN_PROGRESS"));
    }

    @Test
    void requestRevision_whenReasonBlank_returnsBadRequest() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createPendingReviewContract(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/contracts/{contractId}/revision", contractId)
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "reason": ""
                        }
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void acceptMilestone_whenMilestoneDelivered_returnsCompleted() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        JsonNode contract = createMilestoneContract(clientToken, freelancerToken);
        UUID contractId = contract.path("id").traverse(objectMapper)
                .readValueAs(UUID.class);
        UUID milestoneId = contract.path("milestones").get(0).path("id")
                .traverse(objectMapper).readValueAs(UUID.class);
        mockMvc.perform(multipart(
                HttpMethod.PUT, "/api/v1/contracts/{contractId}/deliver", contractId)
                .header("Authorization", bearer(freelancerToken)))
                .andExpect(status().isOk());

        mockMvc.perform(put(
                "/api/v1/contracts/{contractId}/milestones/{milestoneId}/accept",
                contractId, milestoneId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("COMPLETED"));
    }

    @Test
    void acceptMilestone_whenMilestoneMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        JsonNode contract = createMilestoneContract(clientToken, freelancerToken);
        UUID contractId = contract.path("id").traverse(objectMapper)
                .readValueAs(UUID.class);

        mockMvc.perform(put(
                "/api/v1/contracts/{contractId}/milestones/{milestoneId}/accept",
                contractId, UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void acceptDelivery_whenPayoutFails_keepsContractPendingReview() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        String freelancer = loginAs(FREELANCER_EMAIL);
        UUID contractId = createPendingReviewContract(client, freelancer);
        jdbcTemplate.update("DELETE FROM escrow_locks WHERE contract_id = ?", contractId);

        mockMvc.perform(put("/api/v1/contracts/{contractId}/accept", contractId)
                .header("Authorization", bearer(client)))
                .andExpect(status().isNotFound());

        assertThat(jdbcTemplate.queryForObject(
                "SELECT status FROM contracts WHERE contract_id = ?", String.class, contractId))
                .isEqualTo("PENDING_REVIEW");
    }

    @Test
    void requestRevision_whenNoneLeft_opensDispute() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        UUID contractId = createPendingReviewContract(client, loginAs(FREELANCER_EMAIL));
        jdbcTemplate.update(
                "UPDATE contracts SET remaining_revisions = 0 WHERE contract_id = ?", contractId);

        mockMvc.perform(put("/api/v1/contracts/{contractId}/revision", contractId)
                .header("Authorization", bearer(client))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"reason\": \"Still wrong\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("DISPUTED"));

        assertThat(jdbcTemplate.queryForObject(
                "SELECT reason FROM disputes WHERE contract_id = ?", String.class, contractId))
                .contains("Still wrong");
    }
}
