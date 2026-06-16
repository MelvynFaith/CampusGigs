package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class ReviewControllerTest extends ControllerIntegrationTest {

    @Test
    void submitReview_whenContractCompleted_returnsCreatedReview()
            throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID contractId = createCompletedContract(clientToken, freelancerToken);

        mockMvc.perform(post("/api/v1/contracts/{contractId}/reviews",
                contractId)
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "rating": 5,
                          "comment": "Excellent work."
                        }
                        """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.rating").value(5));
    }

    @Test
    void submitReview_whenRatingInvalid_returnsBadRequest() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(post("/api/v1/contracts/{contractId}/reviews",
                UUID.randomUUID())
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "rating": 6,
                          "comment": "Invalid rating."
                        }
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }
}
