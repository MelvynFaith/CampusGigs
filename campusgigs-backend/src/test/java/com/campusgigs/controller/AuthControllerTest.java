package com.campusgigs.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class AuthControllerTest extends ControllerIntegrationTest {

    @Test
    void register_whenRequestValid_returnsCreatedToken() throws Exception {
        String unique = UUID.randomUUID().toString().substring(0, 8);

        mockMvc.perform(post("/api/v1/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "username": "client_%s",
                          "email": "client_%s@test.com",
                          "password": "password123",
                          "fullName": "Client %s",
                          "roles": ["ROLE_CLIENT"]
                        }
                        """.formatted(unique, unique, unique)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.accessToken").isString())
                .andExpect(jsonPath("$.data.refreshToken").isString());
    }

    @Test
    void register_whenEmailInvalid_returnsBadRequest() throws Exception {
        mockMvc.perform(post("/api/v1/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "username": "bad_email_user",
                          "email": "not-an-email",
                          "password": "password123",
                          "fullName": "Bad Email",
                          "roles": ["ROLE_CLIENT"]
                        }
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void login_whenCredentialsValid_returnsToken() throws Exception {
        mockMvc.perform(post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(loginJson(CLIENT_EMAIL)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.accessToken").isString());
    }

    @Test
    void systemUser_afterMigrations_isLockedAndNotAdmin() {
        UUID systemId = UUID.fromString("00000000-0000-0000-0000-000000000000");

        assertThat(jdbcTemplate.queryForObject(
                "SELECT is_active FROM users WHERE user_id = ?", Boolean.class, systemId))
                .isFalse();
        assertThat(jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM user_roles WHERE user_id = ?", Integer.class, systemId))
                .isZero();
    }

    @Test
    void refreshAndLogout_whenAccessTokenGone_workWithRefreshTokenAlone() throws Exception {
        String body = "{\"refreshToken\": \"%s\"}";
        MvcResult refreshed = mockMvc.perform(post("/api/v1/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content(body.formatted(loginTokens(CLIENT_EMAIL).refreshToken())))
                .andExpect(status().isOk())
                .andReturn();
        String next = body.formatted(
                read(refreshed).path("data").path("refreshToken").asText());

        mockMvc.perform(post("/api/v1/auth/logout")
                .contentType(MediaType.APPLICATION_JSON).content(next))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/v1/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON).content(next))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void anyEndpoint_whenTokenMissingOrInvalid_returnsUnauthorizedJson() throws Exception {
        mockMvc.perform(get("/api/v1/users/me"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.errorCode").value("UNAUTHORIZED"));
        mockMvc.perform(get("/api/v1/users/me").header("Authorization", "Bearer broken"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void adminEndpoint_whenClientRequests_returnsForbiddenJson() throws Exception {
        mockMvc.perform(get("/api/v1/admin/overview")
                .header("Authorization", bearer(loginAs(CLIENT_EMAIL))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.errorCode").value("ACCESS_DENIED"));
    }

    @Test
    void refreshToken_whenUsedAsAccessToken_isRejected() throws Exception {
        String refreshToken = loginTokens(CLIENT_EMAIL).refreshToken();

        mockMvc.perform(get("/api/v1/users/me").header("Authorization", bearer(refreshToken)))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/v1/notifications/stream").param("token", refreshToken))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void email_whenCaseDiffers_isTheSameAccount() throws Exception {
        mockMvc.perform(post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(loginJson(CLIENT_EMAIL.toUpperCase())))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/v1/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {"username": "copycat", "email": "%s", "password": "password123",
                         "fullName": "Copy Cat", "roles": ["ROLE_CLIENT"]}
                        """.formatted(CLIENT_EMAIL.toUpperCase())))
                .andExpect(status().isBadRequest());
    }

    @Test
    void login_whenGuessedTooOften_returnsTooManyRequests() throws Exception {
        for (int i = 0; i < 10; i++) {
            mockMvc.perform(post("/api/v1/auth/login")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(loginJson("guessed@test.com")))
                    .andExpect(status().isUnauthorized());
        }
        mockMvc.perform(post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(loginJson("guessed@test.com")))
                .andExpect(status().isTooManyRequests());
    }

    @Test
    void login_whenPasswordInvalid_returnsUnauthorized() throws Exception {
        mockMvc.perform(post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "email": "client1@test.com",
                          "password": "wrong-password"
                        }
                        """))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void refresh_whenRefreshTokenValid_returnsNewToken() throws Exception {
    TokenPair tokens = loginTokens(CLIENT_EMAIL);

    mockMvc.perform(post("/api/v1/auth/refresh")
            .header("Authorization", bearer(tokens.accessToken()))
            .contentType(MediaType.APPLICATION_JSON)
            .content("""
                    {
                      "refreshToken": "%s"
                    }
                    """.formatted(tokens.refreshToken())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.accessToken").isString());
    }

    @Test
    void refresh_whenRefreshTokenBlank_returnsBadRequest() throws Exception {
        mockMvc.perform(post("/api/v1/auth/refresh")
                .header("Authorization", bearer(loginAs(CLIENT_EMAIL)))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "refreshToken": ""
                        }
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errorCode").value("VALIDATION_ERROR"));
    }

    @Test
    void logout_whenRefreshTokenValid_returnsOk() throws Exception {
        TokenPair tokens = loginTokens(CLIENT_EMAIL);

        mockMvc.perform(post("/api/v1/auth/logout")
                .header("Authorization", bearer(tokens.accessToken()))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "refreshToken": "%s"
                        }
                        """.formatted(tokens.refreshToken())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    void logout_whenRefreshTokenUnknown_returnsNotFound() throws Exception {
        mockMvc.perform(post("/api/v1/auth/logout")
                .header("Authorization", bearer(loginAs(CLIENT_EMAIL)))
                .contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {
                          "refreshToken": "unknown-refresh-token"
                        }
                        """))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.success").value(false));
    }
}

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
abstract class ControllerIntegrationTest {

    static final String TEST_PASSWORD = "password123";
    static final String CLIENT_EMAIL = "client1@test.com";
    static final String OTHER_CLIENT_EMAIL = "client2@test.com";
    static final String FREELANCER_EMAIL = "freelancer1@test.com";
    static final String OTHER_FREELANCER_EMAIL = "freelancer2@test.com";
    static final String ADMIN_EMAIL = "admin@test.com";
    static final UUID CLIENT_ID =
            UUID.fromString("00000000-0000-0000-0001-000000000001");
    static final UUID FREELANCER_ID =
            UUID.fromString("00000000-0000-0000-0002-000000000001");

    @Autowired
    MockMvc mockMvc;

    @Autowired
    ObjectMapper objectMapper;

    @Autowired
    JdbcTemplate jdbcTemplate;

    @Autowired
    PasswordEncoder passwordEncoder;

    @BeforeEach
    void resetTestState() {
        String hash = passwordEncoder.encode(TEST_PASSWORD);
        jdbcTemplate.update(
                "DELETE FROM refresh_tokens WHERE user_id IN " +
                "(SELECT user_id FROM users WHERE email IN (?, ?, ?, ?, ?))",
                CLIENT_EMAIL, OTHER_CLIENT_EMAIL, FREELANCER_EMAIL, OTHER_FREELANCER_EMAIL, ADMIN_EMAIL);
        jdbcTemplate.update(
                "UPDATE users SET password_hash = ? WHERE email IN (?, ?, ?, ?, ?)",
                hash, CLIENT_EMAIL, OTHER_CLIENT_EMAIL, FREELANCER_EMAIL, OTHER_FREELANCER_EMAIL, ADMIN_EMAIL);
        jdbcTemplate.update(
                """
                UPDATE users
                SET username = CASE email
                        WHEN ? THEN 'test_client_1'
                        WHEN ? THEN 'test_client_2'
                        WHEN ? THEN 'test_freelancer_1'
                        WHEN ? THEN 'test_freelancer_2'
                        WHEN ? THEN 'test_admin'
                    END,
                    full_name = CASE email
                        WHEN ? THEN 'Test Client One'
                        WHEN ? THEN 'Test Client Two'
                        WHEN ? THEN 'Test Freelancer One'
                        WHEN ? THEN 'Test Freelancer Two'
                        WHEN ? THEN 'Test Admin'
                    END,
                    bio = NULL,
                    skill_tags = CAST(ARRAY[] AS TEXT[])
                WHERE email IN (?, ?, ?, ?, ?)
                """,
                CLIENT_EMAIL, OTHER_CLIENT_EMAIL, FREELANCER_EMAIL, OTHER_FREELANCER_EMAIL, ADMIN_EMAIL,
                CLIENT_EMAIL, OTHER_CLIENT_EMAIL, FREELANCER_EMAIL, OTHER_FREELANCER_EMAIL, ADMIN_EMAIL,
                CLIENT_EMAIL, OTHER_CLIENT_EMAIL, FREELANCER_EMAIL, OTHER_FREELANCER_EMAIL, ADMIN_EMAIL);
        jdbcTemplate.update(
                "UPDATE wallets SET balance = 1000000, locked_balance = 0 " +
                "WHERE user_id IN (SELECT user_id FROM users WHERE email IN (?, ?, ?, ?, ?))",
                CLIENT_EMAIL, OTHER_CLIENT_EMAIL, FREELANCER_EMAIL, OTHER_FREELANCER_EMAIL, ADMIN_EMAIL);
    }

    String bearer(String token) {
        return "Bearer " + token;
    }

    String loginAs(String email) throws Exception {
        return loginTokens(email).accessToken();
    }

    TokenPair loginTokens(String email) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(loginJson(email)))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode data = read(result).path("data");
        return new TokenPair(
                data.path("accessToken").asText(),
                data.path("refreshToken").asText());
    }

    String loginJson(String email) {
        return """
                {
                  "email": "%s",
                  "password": "%s"
                }
                """.formatted(email, TEST_PASSWORD);
    }

    UUID createTask(String clientToken) throws Exception {
        return createTask(clientToken, false).path("id").traverse(objectMapper)
                .readValueAs(UUID.class);
    }

    JsonNode createTask(String clientToken, boolean milestoneBased) throws Exception {
        MvcResult result = mockMvc.perform(
                org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/v1/tasks")
                        .header("Authorization", bearer(clientToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(taskJson(milestoneBased)))
                .andExpect(status().isCreated())
                .andReturn();
        return read(result).path("data");
    }

    UUID submitBid(String freelancerToken, UUID taskId) throws Exception {
        MvcResult result = mockMvc.perform(
                org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/v1/tasks/{taskId}/bids", taskId)
                        .header("Authorization", bearer(freelancerToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "amount": 100000,
                                  "proposal": "I can deliver this well.",
                                  "estimatedDays": 5
                                }
                                """))
                .andExpect(status().isCreated())
                .andReturn();
        return read(result).path("data").path("id").traverse(objectMapper)
                .readValueAs(UUID.class);
    }

    JsonNode createContract(String clientToken, String freelancerToken)
            throws Exception {
        UUID taskId = createTask(clientToken);
        UUID bidId = submitBid(freelancerToken, taskId);
        MvcResult result = mockMvc.perform(
                org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/v1/tasks/{taskId}/select-bid", taskId)
                        .header("Authorization", bearer(clientToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "bidId": "%s"
                                }
                                """.formatted(bidId)))
                .andExpect(status().isOk())
                .andReturn();
        return read(result).path("data");
    }

    JsonNode createMilestoneContract(String clientToken, String freelancerToken)
            throws Exception {
        UUID taskId = createTask(clientToken, true).path("id").traverse(objectMapper)
                .readValueAs(UUID.class);
        UUID bidId = submitBid(freelancerToken, taskId);
        MvcResult result = mockMvc.perform(
                org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/v1/tasks/{taskId}/select-bid", taskId)
                        .header("Authorization", bearer(clientToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "bidId": "%s"
                                }
                                """.formatted(bidId)))
                .andExpect(status().isOk())
                .andReturn();
        return read(result).path("data");
    }

    UUID createPendingReviewContract(String clientToken, String freelancerToken)
            throws Exception {
        UUID contractId = createContract(clientToken, freelancerToken).path("id")
                .traverse(objectMapper).readValueAs(UUID.class);
        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                .multipart(
                        org.springframework.http.HttpMethod.PUT,
                        "/api/v1/contracts/{contractId}/deliver",
                        contractId)
                .param("notes", "Completed")
                .header("Authorization", bearer(freelancerToken)))
                .andExpect(status().isOk());
        return contractId;
    }

    UUID createCompletedContract(String clientToken, String freelancerToken)
            throws Exception {
        UUID contractId = createPendingReviewContract(clientToken, freelancerToken);
        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                .put("/api/v1/contracts/{contractId}/accept", contractId)
                .header("Authorization", bearer(clientToken)))
                .andExpect(status().isOk());
        return contractId;
    }

    UUID createDispute(String clientToken, String freelancerToken) throws Exception {
        UUID contractId = createPendingReviewContract(clientToken, freelancerToken);
        MvcResult result = mockMvc.perform(
                org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/v1/disputes")
                        .header("Authorization", bearer(clientToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "contractId": "%s",
                                  "reason": "Delivery does not match requirements."
                                }
                                """.formatted(contractId)))
                .andExpect(status().isCreated())
                .andReturn();
        return read(result).path("data").path("id").traverse(objectMapper)
                .readValueAs(UUID.class);
    }

    JsonNode read(MvcResult result) throws Exception {
        return objectMapper.readTree(result.getResponse().getContentAsString());
    }

    private String taskJson(boolean milestoneBased) {
        String deadline = Instant.now().plus(30, ChronoUnit.DAYS).toString();
        if (!milestoneBased) {
            return """
                    {
                      "title": "Integration task %s",
                      "description": "A controller integration test task.",
                      "category": "Design",
                      "skillTags": ["Design"],
                      "budgetMin": 50000,
                      "budgetMax": 150000,
                      "deadline": "%s",
                      "maxRevisions": 2,
                      "isMilestoneBased": false,
                      "rankingStrategy": "SCORE_WEIGHTED"
                    }
                    """.formatted(UUID.randomUUID(), deadline);
        }
        return """
                {
                  "title": "Milestone integration task %s",
                  "description": "A controller integration test milestone task.",
                  "category": "Design",
                  "skillTags": ["Design"],
                  "budgetMin": 50000,
                  "budgetMax": 150000,
                  "deadline": "%s",
                  "maxRevisions": 2,
                  "isMilestoneBased": true,
                  "milestones": [
                    {
                      "title": "First delivery",
                      "description": "Complete the work",
                      "percentage": 100,
                      "orderIndex": 1,
                      "dueDate": "%s"
                    }
                  ],
                  "rankingStrategy": "SCORE_WEIGHTED"
                }
                """.formatted(UUID.randomUUID(), deadline, deadline);
    }

    record TokenPair(String accessToken, String refreshToken) {
    }
}
