package com.campusgigs.security;

import com.campusgigs.exception.TooManyRequestsException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

/**
 * Slows down password guessing. Failures are counted per account and address, so
 * an attacker cannot lock the real owner out, and per address, so one machine
 * cannot try many accounts. Kept in memory: each backend instance counts alone.
 */
@Component
public class LoginAttemptLimiter {

    static final int MAX_PER_ACCOUNT = 10;
    static final int MAX_PER_ADDRESS = 100;
    static final Duration WINDOW = Duration.ofMinutes(15);
    private static final int CLEANUP_THRESHOLD = 10_000;

    private final Map<String, Failures> failures = new ConcurrentHashMap<>();
    private final Clock clock;

    @Autowired
    public LoginAttemptLimiter() {
        this(Clock.systemUTC());
    }

    LoginAttemptLimiter(Clock clock) {
        this.clock = clock;
    }

    public void requireAllowed(String email, String address) {
        if (count(accountKey(email, address)) >= MAX_PER_ACCOUNT
                || count(address) >= MAX_PER_ADDRESS) {
            throw new TooManyRequestsException(
                    "Too many failed logins. Try again in 15 minutes.");
        }
    }

    public void recordFailure(String email, String address) {
        if (failures.size() > CLEANUP_THRESHOLD) {
            failures.values().removeIf(this::expired);
        }
        increment(accountKey(email, address));
        increment(address);
    }

    public void recordSuccess(String email, String address) {
        failures.remove(accountKey(email, address));
    }

    private void increment(String key) {
        failures.compute(key, (ignored, current) -> current == null || expired(current)
                ? new Failures(1, clock.instant())
                : new Failures(current.count() + 1, current.since()));
    }

    private int count(String key) {
        Failures current = failures.get(key);
        return current == null || expired(current) ? 0 : current.count();
    }

    private boolean expired(Failures current) {
        return current.since().plus(WINDOW).isBefore(clock.instant());
    }

    private String accountKey(String email, String address) {
        return address + "|" + email.trim().toLowerCase();
    }

    private record Failures(int count, Instant since) {
    }
}
