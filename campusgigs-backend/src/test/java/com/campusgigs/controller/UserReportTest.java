package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class UserReportTest extends ControllerIntegrationTest {

    private String client;

    @BeforeEach
    void clear() throws Exception {
        jdbcTemplate.update("DELETE FROM user_reports");
        client = loginAs(CLIENT_EMAIL);
    }

    @Test
    void report_isStoredOnceAndResolvedByAnAdmin() throws Exception {
        String id = read(report(FREELANCER_ID)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("PENDING"))
                .andReturn()).path("data").path("id").asString();
        report(FREELANCER_ID).andExpect(status().isBadRequest());

        resolve(client, id, "REVIEWED").andExpect(status().isForbidden());
        String admin = loginAs(ADMIN_EMAIL);
        resolve(admin, id, "PENDING").andExpect(status().isBadRequest());
        resolve(admin, UUID.randomUUID().toString(), "REVIEWED").andExpect(status().isNotFound());
        resolve(admin, id, "REVIEWED")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.adminNote").value("Warned"));

        mockMvc.perform(get("/api/v1/admin/reports").param("status", "REVIEWED")
                        .header("Authorization", bearer(admin)))
                .andExpect(jsonPath("$.data.content[0].id").value(id))
                .andExpect(jsonPath("$.data.content[0].reportedUsername")
                        .value("test_freelancer_1"));
    }

    @Test
    void report_whenSelfOrUnknownUser_isRejected() throws Exception {
        report(CLIENT_ID).andExpect(status().isBadRequest());
        report(UUID.randomUUID()).andExpect(status().isNotFound());
    }

    private ResultActions report(UUID userId) throws Exception {
        return mockMvc.perform(post("/api/v1/users/{id}/report", userId)
                .header("Authorization", bearer(client))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {"reportedUserId": "%s", "category": "SPAM", "description": "Ads"}
                        """.formatted(userId)));
    }

    private ResultActions resolve(String token, String reportId, String status) throws Exception {
        return mockMvc.perform(patch("/api/v1/admin/reports/{id}/resolve", reportId)
                .header("Authorization", bearer(token))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {"status": "%s", "adminNote": "Warned"}
                        """.formatted(status)));
    }
}
