package com.campusgigs.controller;

import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

class NotificationControllerTest extends ControllerIntegrationTest {

    private static final String URL = "/api/v1/notifications";

    private String client;
    private String freelancer;

    @BeforeEach
    void clear() throws Exception {
        jdbcTemplate.update("DELETE FROM notifications");
        client = loginAs(CLIENT_EMAIL);
        freelancer = loginAs(FREELANCER_EMAIL);
    }

    @Test
    void newBid_notifiesTheClientOnly() throws Exception {
        submitBid(freelancer, createTask(client));

        list(client)
                .andExpect(jsonPath("$.data", hasSize(1)))
                .andExpect(jsonPath("$.data[0].type").value("BID_PLACED"))
                .andExpect(jsonPath("$.data[0].read").value(false));
        list(freelancer).andExpect(jsonPath("$.data", hasSize(0)));
    }

    @Test
    void chatMessages_collapseIntoOneNotification() throws Exception {
        String contractId = createContract(client, freelancer).path("id").asString();
        jdbcTemplate.update("DELETE FROM notifications");

        for (String body : new String[] {"first", "second"}) {
            mockMvc.perform(multipart("/api/v1/contracts/{id}/messages", contractId)
                            .param("body", body)
                            .header("Authorization", bearer(client)))
                    .andExpect(status().isOk());
        }

        list(freelancer)
                .andExpect(jsonPath("$.data", hasSize(1)))
                .andExpect(jsonPath("$.data[0].body").value("second"));
        expectUnread(freelancer, 1);
    }

    @Test
    void markRead_worksForTheRecipientOnly() throws Exception {
        submitBid(freelancer, createTask(client));
        submitBid(freelancer, createTask(client));
        String id = read(list(client).andReturn())
                .path("data").path(0).path("id").asString();

        mockMvc.perform(put(URL + "/{id}/read", id).header("Authorization", bearer(freelancer)))
                .andExpect(status().isForbidden());
        expectUnread(client, 2);

        mockMvc.perform(put(URL + "/{id}/read", id).header("Authorization", bearer(client)))
                .andExpect(status().isOk());
        expectUnread(client, 1);

        mockMvc.perform(put(URL + "/read-all").header("Authorization", bearer(client)))
                .andExpect(status().isOk());
        expectUnread(client, 0);
    }

    private ResultActions list(String token) throws Exception {
        return mockMvc.perform(get(URL).header("Authorization", bearer(token)))
                .andExpect(status().isOk());
    }

    private void expectUnread(String token, int count) throws Exception {
        mockMvc.perform(get(URL + "/unread-count").header("Authorization", bearer(token)))
                .andExpect(jsonPath("$.data.unreadCount").value(count));
    }
}
