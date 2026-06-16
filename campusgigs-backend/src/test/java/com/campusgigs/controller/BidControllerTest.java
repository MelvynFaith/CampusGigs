package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class BidControllerTest extends ControllerIntegrationTest {

    @Test
    void getBidsForTask_whenTaskExists_returnsBids() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID taskId = createTask(clientToken);
        submitBid(freelancerToken, taskId);

        mockMvc.perform(get("/api/v1/tasks/{taskId}/bids", taskId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data[0].taskId").value(taskId.toString()));
    }

    @Test
    void getBidsForTask_whenTaskMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/tasks/{taskId}/bids", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    void submitBid_whenRequestValid_returnsCreatedBid() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID taskId = createTask(clientToken);

        mockMvc.perform(post("/api/v1/tasks/{taskId}/bids", taskId)
                .header("Authorization", bearer(freelancerToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "amount": 90000,
                          "proposal": "I can complete this task.",
                          "estimatedDays": 4
                        }
                        """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.status").value("SUBMITTED"));
    }

    @Test
    void submitBid_whenAmountInvalid_returnsBadRequest() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID taskId = createTask(clientToken);

        mockMvc.perform(post("/api/v1/tasks/{taskId}/bids", taskId)
                .header("Authorization", bearer(freelancerToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "amount": 0,
                          "proposal": "Invalid amount.",
                          "estimatedDays": 4
                        }
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void shortlistBid_whenBidSubmitted_returnsShortlistedBid() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID taskId = createTask(clientToken);
        UUID bidId = submitBid(freelancerToken, taskId);

        mockMvc.perform(put("/api/v1/tasks/{taskId}/bids/{bidId}/shortlist",
                taskId, bidId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("SHORTLISTED"));
    }

    @Test
    void shortlistBid_whenBidMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        UUID taskId = createTask(clientToken);

        mockMvc.perform(put("/api/v1/tasks/{taskId}/bids/{bidId}/shortlist",
                taskId, UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.success").value(false));
    }
}
