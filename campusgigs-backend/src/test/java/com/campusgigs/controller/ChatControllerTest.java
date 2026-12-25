package com.campusgigs.controller;

import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockMultipartHttpServletRequestBuilder;
import tools.jackson.databind.JsonNode;

class ChatControllerTest extends ControllerIntegrationTest {

    private String client;
    private String freelancer;
    private String messages;

    @BeforeEach
    void openContract() throws Exception {
        client = loginAs(CLIENT_EMAIL);
        freelancer = loginAs(FREELANCER_EMAIL);
        messages = "/api/v1/contracts/"
                + createContract(client, freelancer).path("id").asString() + "/messages";
    }

    @Test
    void messages_arePagedNewestFirst() throws Exception {
        for (String body : new String[] {"one", "two", "three"}) {
            send(client, body).andExpect(status().isOk());
        }

        JsonNode firstPage = read(mockMvc.perform(get(messages).param("size", "2")
                        .header("Authorization", bearer(freelancer)))
                .andExpect(jsonPath("$.data[0].body").value("three"))
                .andExpect(jsonPath("$.data[1].body").value("two"))
                .andExpect(jsonPath("$.data[0].senderUsername").value("test_client_1"))
                .andReturn());
        mockMvc.perform(get(messages)
                        .param("before", firstPage.path("data").path(1).path("createdAt").asString())
                        .header("Authorization", bearer(freelancer)))
                .andExpect(jsonPath("$.data", hasSize(1)))
                .andExpect(jsonPath("$.data[0].body").value("one"));
    }

    @Test
    void unreadCount_countsOnlyTheOtherSideAndResetsWhenRead() throws Exception {
        send(client, "hello");
        send(client, "are you there?");

        expectUnread(freelancer, 2);
        expectUnread(client, 0);

        mockMvc.perform(put(messages + "/read").header("Authorization", bearer(freelancer)))
                .andExpect(status().isOk());
        expectUnread(freelancer, 0);
    }

    @Test
    void attachment_canBeDownloadedByTheOtherSideOnly() throws Exception {
        byte[] data = "brief".getBytes();
        JsonNode message = read(send(client, null,
                        new MockMultipartFile("files", "my \"brief\" é.txt", "text/plain", data))
                .andExpect(status().isOk())
                .andReturn()).path("data");
        String url = message.path("attachments").path(0).path("downloadUrl").asString();

        mockMvc.perform(get(url).header("Authorization", bearer(freelancer)))
                .andExpect(status().isOk())
                .andExpect(content().contentType("text/plain"))
                .andExpect(content().bytes(data))
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.containsString(
                                "filename*=UTF-8''my%20%22brief%22%20%C3%A9.txt")));
        mockMvc.perform(get(url).header("Authorization", bearer(loginAs(OTHER_CLIENT_EMAIL))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get(url.replace(message.path("id").asString(), UUID.randomUUID().toString()))
                        .header("Authorization", bearer(freelancer)))
                .andExpect(status().isNotFound());
    }

    @Test
    void sendMessage_whenEmptyOrFileTypeNotAllowed_isRejected() throws Exception {
        send(client, "  ").andExpect(status().isBadRequest());
        send(client, "look", new MockMultipartFile("files", "x.html", "text/html", new byte[] {1}))
                .andExpect(status().isBadRequest());
    }

    private void expectUnread(String token, int count) throws Exception {
        mockMvc.perform(get(messages + "/unread-count").header("Authorization", bearer(token)))
                .andExpect(jsonPath("$.data.unreadCount").value(count));
    }

    private ResultActions send(String token, String body, MockMultipartFile... files)
            throws Exception {
        MockMultipartHttpServletRequestBuilder request = multipart(messages);
        for (MockMultipartFile file : files) {
            request.file(file);
        }
        if (body != null) {
            request.param("body", body);
        }
        return mockMvc.perform(request.header("Authorization", bearer(token)));
    }
}
