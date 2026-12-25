package com.campusgigs.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.MvcResult;

class AccessControlTest extends ControllerIntegrationTest {

    @Test
    void getDisputes_whenContractMissing_neverListsEveryDispute() throws Exception {
        mockMvc.perform(get("/api/v1/disputes")
                .header("Authorization", bearer(loginAs(CLIENT_EMAIL))))
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.data").doesNotExist());
    }

    @Test
    void getContractByTask_whenOutsider_isDenied() throws Exception {
        JsonNode contract = createContract(loginAs(CLIENT_EMAIL), loginAs(FREELANCER_EMAIL));
        String url = "/api/v1/tasks/" + contract.path("taskId").asText() + "/contract";

        mockMvc.perform(get(url)
                .header("Authorization", bearer(loginAs(OTHER_FREELANCER_EMAIL))))
                .andExpect(status().is4xxClientError());
        mockMvc.perform(get(url)
                .header("Authorization", bearer(loginAs(FREELANCER_EMAIL))))
                .andExpect(status().isOk());
    }

    @Test
    void taskStream_whenOutsiderListens_receivesNoChat() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        String freelancer = loginAs(FREELANCER_EMAIL);
        JsonNode contract = createContract(client, freelancer);
        String stream = "/api/v1/tasks/" + contract.path("taskId").asText() + "/stream";
        MvcResult outsider = mockMvc.perform(get(stream)
                .param("token", loginAs(OTHER_CLIENT_EMAIL))).andReturn();
        MvcResult participant = mockMvc.perform(get(stream)
                .param("token", freelancer)).andReturn();

        mockMvc.perform(multipart("/api/v1/contracts/{id}/messages", contract.path("id").asText())
                .param("body", "private-message")
                .header("Authorization", bearer(client)))
                .andExpect(status().is2xxSuccessful());

        assertThat(participant.getResponse().getContentAsString()).contains("private-message");
        assertThat(outsider.getResponse().getContentAsString()).doesNotContain("private-message");
    }

    @Test
    void streams_whenTokenInvalid_areDenied() throws Exception {
        mockMvc.perform(get("/api/v1/tasks/{id}/stream", UUID.randomUUID()).param("token", "bad"))
                .andExpect(status().is4xxClientError());
        mockMvc.perform(get("/api/v1/notifications/stream").param("token", "bad"))
                .andExpect(status().is4xxClientError());
    }

    @Test
    void bids_areVisibleToOwnerAndBidderOnly() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        UUID taskId = createTask(client);
        submitBid(loginAs(FREELANCER_EMAIL), taskId);

        assertThat(visibleBids(taskId, client)).isEqualTo(1);
        assertThat(visibleBids(taskId, loginAs(FREELANCER_EMAIL))).isEqualTo(1);
        assertThat(visibleBids(taskId, loginAs(OTHER_FREELANCER_EMAIL))).isZero();
        assertThat(visibleBids(taskId, loginAs(OTHER_CLIENT_EMAIL))).isZero();
    }

    @Test
    void email_isHiddenFromOtherUsersButNotAdmins() throws Exception {
        mockMvc.perform(get("/api/v1/users/{id}", CLIENT_ID)
                .header("Authorization", bearer(loginAs(FREELANCER_EMAIL))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.email").isEmpty());
        mockMvc.perform(get("/api/v1/users/{id}", CLIENT_ID)
                .header("Authorization", bearer(loginAs(ADMIN_EMAIL))))
                .andExpect(jsonPath("$.data.email").value(CLIENT_EMAIL));
    }

    /** Checks both places that return bids agree, and that the count stays public. */
    private int visibleBids(UUID taskId, String token) throws Exception {
        JsonNode detail = read(mockMvc.perform(get("/api/v1/tasks/{id}", taskId)
                .header("Authorization", bearer(token))).andReturn()).path("data");
        JsonNode list = read(mockMvc.perform(get("/api/v1/tasks/{id}/bids", taskId)
                .header("Authorization", bearer(token))).andReturn()).path("data");
        assertThat(detail.path("task").path("bidCount").asInt()).isEqualTo(1);
        assertThat(detail.path("bids").size()).isEqualTo(list.size());
        return list.size();
    }
}
