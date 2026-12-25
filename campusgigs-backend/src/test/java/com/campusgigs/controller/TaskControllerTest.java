package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class TaskControllerTest extends ControllerIntegrationTest {

    @Test
    void getOpenTasks_whenAuthenticated_returnsPage() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        createTask(clientToken);

        mockMvc.perform(get("/api/v1/tasks")
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.content").isArray());
    }

    @Test
    void getOpenTasks_whenUnauthenticated_returnsUnauthorized() throws Exception {
        mockMvc.perform(get("/api/v1/tasks"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void createTask_whenRequestValid_returnsCreatedTask() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(post("/api/v1/tasks")
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content(validTaskJson()))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.status").value("OPEN"));
    }

    @Test
    void createTask_whenTitleBlank_returnsBadRequest() throws Exception {
    String clientToken = loginAs(CLIENT_EMAIL);

    mockMvc.perform(post("/api/v1/tasks")
            .header("Authorization", bearer(clientToken))
            .contentType(MediaType.APPLICATION_JSON)
            .content("""
                    {
                      "title": "",
                      "description": "Design a poster.",
                      "category": "Design",
                      "budgetMin": 50000,
                      "budgetMax": 150000,
                      "deadline": "%s",
                      "maxRevisions": 2,
                      "isMilestoneBased": false,
                      "rankingStrategy": "SCORE_WEIGHTED"
                    }
                    """.formatted(Instant.now().plus(30, ChronoUnit.DAYS))))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void getTask_whenTaskExists_returnsTaskDetail() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        UUID taskId = createTask(clientToken);

        mockMvc.perform(get("/api/v1/tasks/{taskId}", taskId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.task.id").value(taskId.toString()));
    }

    @Test
    void getTask_whenTaskMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/tasks/{taskId}", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    void selectBid_whenBidExists_returnsContract() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        UUID taskId = createTask(clientToken);
        UUID bidId = submitBid(freelancerToken, taskId);

        mockMvc.perform(post("/api/v1/tasks/{taskId}/select-bid", taskId)
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "bidId": "%s"
                        }
                        """.formatted(bidId)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.status").value("IN_PROGRESS"));
    }

    @Test
    void selectBid_whenBidMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        UUID taskId = createTask(clientToken);

        mockMvc.perform(post("/api/v1/tasks/{taskId}/select-bid", taskId)
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "bidId": "%s"
                        }
                        """.formatted(UUID.randomUUID())))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void cancelTask_whenTaskOpen_returnsCancelledTask() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        UUID taskId = createTask(clientToken);

        mockMvc.perform(put("/api/v1/tasks/{taskId}/cancel", taskId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("CANCELLED"));
    }

    @Test
    void cancelTask_whenTaskMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(put("/api/v1/tasks/{taskId}/cancel", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    private String validTaskJson() {
        return """
                {
                  "title": "Integration poster %s",
                  "description": "Design a poster for an integration test.",
                  "category": "Design",
                  "skillTags": ["Illustrator"],
                  "budgetMin": 50000,
                  "budgetMax": 150000,
                  "deadline": "%s",
                  "maxRevisions": 2,
                  "isMilestoneBased": false,
                  "rankingStrategy": "SCORE_WEIGHTED"
                }
                """.formatted(UUID.randomUUID(),
                Instant.now().plus(30, ChronoUnit.DAYS));
    }
}
