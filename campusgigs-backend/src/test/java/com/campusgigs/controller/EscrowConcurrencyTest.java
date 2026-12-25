package com.campusgigs.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.stream.IntStream;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.Timeout;
import org.springframework.http.MediaType;

class EscrowConcurrencyTest extends ControllerIntegrationTest {

    @Test
    @Timeout(60)
    void acceptDelivery_whenClickedTwiceAtOnce_paysFreelancerOnce() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        String freelancer = loginAs(FREELANCER_EMAIL);
        // A second open escrow for the same client: its locked funds are what a
        // double payout used to take.
        createContract(client, freelancer);
        UUID contractId = createPendingReviewContract(client, freelancer);
        BigDecimal before = balance(FREELANCER_ID);

        List<Integer> statuses = inParallel(2, () -> mockMvc.perform(
                        put("/api/v1/contracts/{id}/accept", contractId)
                                .header("Authorization", bearer(client)))
                .andReturn().getResponse().getStatus());

        assertThat(statuses).containsExactlyInAnyOrder(200, 400);
        assertThat(balance(FREELANCER_ID).subtract(before)).isEqualByComparingTo("100000");
        assertThat(jdbcTemplate.queryForObject(
                "SELECT locked_balance FROM wallets WHERE user_id = ?",
                BigDecimal.class, CLIENT_ID)).isEqualByComparingTo("100000");
    }

    BigDecimal balance(UUID userId) {
        return jdbcTemplate.queryForObject(
                "SELECT balance FROM wallets WHERE user_id = ?", BigDecimal.class, userId);
    }

    static <T> List<T> inParallel(int count, Callable<T> action) throws Exception {
        CountDownLatch start = new CountDownLatch(1);
        try (ExecutorService pool = Executors.newFixedThreadPool(count)) {
            List<Future<T>> futures = IntStream.range(0, count)
                    .mapToObj(ignored -> pool.submit(() -> {
                        start.await();
                        return action.call();
                    }))
                    .toList();
            start.countDown();
            List<T> results = new java.util.ArrayList<>();
            for (Future<T> future : futures) {
                results.add(future.get(45, TimeUnit.SECONDS));
            }
            return results;
        }
    }

    @Test
    @Timeout(60)
    void topUp_whenManyRunAtOnce_countsEveryOne() throws Exception {
        String client = loginAs(CLIENT_EMAIL);
        BigDecimal before = balance(CLIENT_ID);

        List<Integer> statuses = inParallel(8, () -> mockMvc.perform(
                        post("/api/v1/wallets/me/topup")
                                .header("Authorization", bearer(client))
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"amount\": 10}"))
                .andReturn().getResponse().getStatus());

        assertThat(statuses).containsOnly(200);
        assertThat(balance(CLIENT_ID).subtract(before)).isEqualByComparingTo("80");
    }
}
