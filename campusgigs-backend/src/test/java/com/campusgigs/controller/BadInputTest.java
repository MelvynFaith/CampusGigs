package com.campusgigs.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.request;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;

/** Bad input is the caller's fault, so none of it may end in a 500. */
class BadInputTest extends ControllerIntegrationTest {

    @ParameterizedTest
    @CsvSource(delimiter = '|', value = {
        "GET    | /api/v1/tasks/not-a-uuid                    |                   | 400",
        "GET    | /api/v1/tasks?sort=nope                     |                   | 400",
        "GET    | /api/v1/nothing-here                        |                   | 404",
        "DELETE | /api/v1/tasks                               |                   | 405",
        "GET    | /api/v1/disputes                            |                   | 400",
        "GET    | /api/v1/notifications?before=yesterday      |                   | 400",
        "POST   | /api/v1/tasks                               | {broken           | 400",
        "POST   | /api/v1/wallets/me/topup                    | {\"amount\": 1e20}  | 400",
        "POST   | /api/v1/wallets/me/topup                    | {\"amount\": 1.001} | 400",
        "POST   | /api/v1/wallets/me/withdraw                 | {\"amount\": 9e8}   | 400"
    })
    void badInput_returnsClientError(String method, String url, String body, int expected)
            throws Exception {
        mockMvc.perform(request(HttpMethod.valueOf(method), url)
                .header("Authorization", bearer(loginAs(CLIENT_EMAIL)))
                .contentType(MediaType.APPLICATION_JSON)
                .content(body == null ? "" : body))
                .andExpect(status().is(expected))
                .andExpect(jsonPath("$.success").value(false));
    }
}
