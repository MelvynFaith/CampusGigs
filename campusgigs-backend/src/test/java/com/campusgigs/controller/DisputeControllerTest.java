package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class DisputeControllerTest extends ControllerIntegrationTest {

    @Test
    void raiseDispute_whenContractPendingReview_returnsCreatedDispute()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createPendingReviewContract(clientToken, freelancerToken);

        mockMvc.perform(post("/api/v1/disputes")
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "contractId": "%s",
                          "reason": "The delivered work is incomplete."
                        }
                        """.formatted(contractId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.status").value("RAISED"));
    }

    @Test
    void raiseDispute_whenReasonBlank_returnsBadRequest() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(post("/api/v1/disputes")
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "contractId": "%s",
                          "reason": ""
                        }
                        """.formatted(UUID.randomUUID())))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void getDispute_whenParticipantRequests_returnsDispute() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(get("/api/v1/disputes/{disputeId}", disputeId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.id").value(disputeId.toString()));
    }

    @Test
    void getDispute_whenMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/disputes/{disputeId}", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    void submitEvidence_whenEvidenceWindowOpen_returnsCreatedEvidence()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);
        assignAndOpenEvidence(disputeId, adminToken);

        mockMvc.perform(multipart("/api/v1/disputes/{disputeId}/evidence", disputeId)
                .param("description", "Here is the supporting evidence.")
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.description")
                        .value("Here is the supporting evidence."));
    }

    @Test
    void submitEvidence_whenDescriptionBlank_returnsBadRequest()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(multipart("/api/v1/disputes/{disputeId}/evidence", disputeId)
                .param("description", "")
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void assignAdmin_whenAdminRequests_returnsUnderReview() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/assign", disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("UNDER_REVIEW"));
    }

    @Test
    void assignAdmin_whenClientRequests_returnsForbidden() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/assign", disputeId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.errorCode").value("ACCESS_DENIED"));
    }

    @Test
    void openEvidenceWindow_whenUnderReview_returnsEvidenceCollection()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);
        assignDispute(disputeId, adminToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/evidence-window",
                disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("EVIDENCE_COLLECTION"));
    }

    @Test
    void openEvidenceWindow_whenStillRaised_returnsBadRequest()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/evidence-window",
                disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("INVALID_STATE_TRANSITION"));
    }

    @Test
    void beginDeliberation_whenEvidenceCollection_returnsDeliberating()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);
        assignAndOpenEvidence(disputeId, adminToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/deliberate",
                disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("DELIBERATING"));
    }

    @Test
    void beginDeliberation_whenStillRaised_returnsBadRequest()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/deliberate",
                disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("INVALID_STATE_TRANSITION"));
    }

    @Test
    void resolveDispute_whenDeliberating_returnsResolved() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        String adminToken = loginAs(ADMIN_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);
        assignAndOpenEvidence(disputeId, adminToken);
        deliberate(disputeId, adminToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/resolve", disputeId)
                .header("Authorization", bearer(adminToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "resolution": "RESOLVED_CLIENT",
                          "adminNotes": "Refund client."
                        }
                        """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("RESOLVED_CLIENT"));
    }

    @Test
    void resolveDispute_whenResolutionMissing_returnsBadRequest()
            throws Exception {
        String adminToken = loginAs(ADMIN_EMAIL);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/resolve",
                UUID.randomUUID())
                .header("Authorization", bearer(adminToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "adminNotes": "Missing resolution."
                        }
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void withdrawDispute_whenRaisedByCurrentUser_returnsWithdrawn()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/withdraw",
                disputeId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("WITHDRAWN"));
    }

    @Test
    void withdrawDispute_whenOtherUserRequests_returnsUnauthorized()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID disputeId = createDispute(clientToken, freelancerToken);

        mockMvc.perform(put("/api/v1/disputes/{disputeId}/withdraw",
                disputeId)
                .header("Authorization", bearer(freelancerToken)))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.errorCode").value("UNAUTHORIZED"));
    }

    private void assignAndOpenEvidence(UUID disputeId, String adminToken)
            throws Exception {
        assignDispute(disputeId, adminToken);
        mockMvc.perform(put("/api/v1/disputes/{disputeId}/evidence-window",
                disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isOk());
    }

    private void assignDispute(UUID disputeId, String adminToken) throws Exception {
        mockMvc.perform(put("/api/v1/disputes/{disputeId}/assign", disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isOk());
    }

    private void deliberate(UUID disputeId, String adminToken) throws Exception {
        mockMvc.perform(put("/api/v1/disputes/{disputeId}/deliberate",
                disputeId)
                .header("Authorization", bearer(adminToken)))
                .andExpect(status().isOk());
    }
}
