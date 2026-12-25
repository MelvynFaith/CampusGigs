package com.campusgigs.security;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.campusgigs.exception.TooManyRequestsException;
import java.time.Clock;
import java.time.Instant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class LoginAttemptLimiterTest {

    private static final Instant START = Instant.parse("2030-01-01T00:00:00Z");

    private final Clock clock = mock(Clock.class);
    private final LoginAttemptLimiter limiter = new LoginAttemptLimiter(clock);

    @BeforeEach
    void startClock() {
        when(clock.instant()).thenReturn(START);
    }

    @Test
    void account_whenTooManyFailures_isBlockedOnlyForThatAddress() {
        fail("mel@x.com", "1.1.1.1", LoginAttemptLimiter.MAX_PER_ACCOUNT);

        assertThatThrownBy(() -> limiter.requireAllowed("MEL@x.com", "1.1.1.1"))
                .isInstanceOf(TooManyRequestsException.class);
        assertThatCode(() -> limiter.requireAllowed("mel@x.com", "2.2.2.2"))
                .doesNotThrowAnyException();
    }

    @Test
    void account_whenWindowPassedOrLoginSucceeded_isAllowedAgain() {
        fail("mel@x.com", "1.1.1.1", LoginAttemptLimiter.MAX_PER_ACCOUNT);
        limiter.recordSuccess("mel@x.com", "1.1.1.1");
        assertThatCode(() -> limiter.requireAllowed("mel@x.com", "1.1.1.1"))
                .doesNotThrowAnyException();

        fail("mel@x.com", "1.1.1.1", LoginAttemptLimiter.MAX_PER_ACCOUNT);
        when(clock.instant()).thenReturn(START.plus(LoginAttemptLimiter.WINDOW).plusSeconds(1));
        assertThatCode(() -> limiter.requireAllowed("mel@x.com", "1.1.1.1"))
                .doesNotThrowAnyException();
    }

    @Test
    void address_whenGuessingManyAccounts_isBlocked() {
        for (int i = 0; i < LoginAttemptLimiter.MAX_PER_ADDRESS; i++) {
            limiter.recordFailure("user" + i + "@x.com", "1.1.1.1");
        }

        assertThatThrownBy(() -> limiter.requireAllowed("new@x.com", "1.1.1.1"))
                .isInstanceOf(TooManyRequestsException.class);
    }

    private void fail(String email, String address, int times) {
        for (int i = 0; i < times; i++) {
            limiter.recordFailure(email, address);
        }
    }
}
