package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class UserControllerTest extends ControllerIntegrationTest {

    @Test
    void getUser_whenUserExists_returnsProfile() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/users/{userId}", CLIENT_ID)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.email").value(CLIENT_EMAIL));
    }

    @Test
    void getUser_whenUserMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/users/{userId}", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    void getUserReviews_whenUserExists_returnsReviews() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/users/{userId}/reviews", FREELANCER_ID)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());
    }

    @Test
    void getUserReviews_whenUserMissing_returnsNotFound() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/users/{userId}/reviews", UUID.randomUUID())
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.errorCode").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    void getMe_whenAuthenticated_returnsCurrentUser() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(get("/api/v1/users/me")
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.email").value(CLIENT_EMAIL));
    }

    @Test
    void updateMe_whenValid_returnsUpdatedProfile() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);

        mockMvc.perform(put("/api/v1/users/me")
                .header("Authorization", bearer(clientToken))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "username": "updated_client",
                          "fullName": "Updated Client",
                          "bio": "Profile bio",
                          "skillTags": ["Programming", "Design"]
                        }
                        """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.username").value("updated_client"))
                .andExpect(jsonPath("$.data.fullName").value("Updated Client"))
                .andExpect(jsonPath("$.data.bio").value("Profile bio"))
                .andExpect(jsonPath("$.data.skillTags[0]").value("Programming"))
                .andExpect(jsonPath("$.data.skillTags[1]").value("Design"));
    }

    @Test
    void getMe_whenUnauthenticated_returnsUnauthorized() throws Exception {
        mockMvc.perform(get("/api/v1/users/me"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void getMyTasks_whenAuthenticated_returnsTasks() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        createTask(clientToken);

        mockMvc.perform(get("/api/v1/users/me/tasks")
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());
    }

    @Test
    void getMyTasks_whenUnauthenticated_returnsUnauthorized() throws Exception {
        mockMvc.perform(get("/api/v1/users/me/tasks"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void getMyContracts_whenAuthenticated_returnsContracts() throws Exception {
        String clientToken = loginAs(CLIENT_EMAIL);
        String freelancerToken = loginAs(FREELANCER_EMAIL);
        createContract(clientToken, freelancerToken);

        mockMvc.perform(get("/api/v1/users/me/contracts")
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray());
    }

    @Test
    void getMyContracts_whenUnauthenticated_returnsUnauthorized() throws Exception {
        mockMvc.perform(get("/api/v1/users/me/contracts"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void getMyTasks_whenTaskHasBid_countsIt() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        UUID taskId = createTask(client);
        submitBid(loginAs(FREELANCER_EMAIL), taskId);

        mockMvc.perform(get("/api/v1/users/me/tasks").header("Authorization", bearer(client)))
                .andExpect(jsonPath("$.data[?(@.id == '%s')].bidCount".formatted(taskId)).value(1));
    }
}
