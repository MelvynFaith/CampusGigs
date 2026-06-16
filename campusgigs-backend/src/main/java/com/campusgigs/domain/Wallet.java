package com.campusgigs.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

@Entity
@Table(name = "wallets")
public class Wallet {

    private static final BigDecimal ZERO = BigDecimal.ZERO;

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "wallet_id", nullable = false, updatable = false)
    private UUID id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false, unique = true)
    private User user;

    @Column(
            name = "balance",
            nullable = false,
            precision = 15,
            scale = 2,
            columnDefinition = "numeric(15,2) CHECK (balance >= 0)")
    private BigDecimal balance = ZERO;

    @Column(
            name = "locked_balance",
            nullable = false,
            precision = 15,
            scale = 2,
            columnDefinition = "numeric(15,2) CHECK (locked_balance >= 0)")
    private BigDecimal lockedBalance = ZERO;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public void deductBalance(BigDecimal amount) {
        requirePositive(amount);
        if (getAvailableBalance().compareTo(amount) < 0) {
            throw new IllegalArgumentException("Insufficient available wallet balance");
        }
        balance = balance.subtract(amount);
    }

    public void addBalance(BigDecimal amount) {
        requirePositive(amount);
        balance = balance.add(amount);
    }

    public void lockFunds(BigDecimal amount) {
        requirePositive(amount);
        if (getAvailableBalance().compareTo(amount) < 0) {
            throw new IllegalArgumentException("Insufficient available wallet balance");
        }
        lockedBalance = lockedBalance.add(amount);
    }

    public void unlockFunds(BigDecimal amount) {
        requirePositive(amount);
        if (lockedBalance.compareTo(amount) < 0) {
            throw new IllegalArgumentException("Insufficient locked wallet balance");
        }
        lockedBalance = lockedBalance.subtract(amount);
    }

    public BigDecimal getAvailableBalance() {
        return balance.subtract(lockedBalance);
    }

    private void requirePositive(BigDecimal amount) {
        if (amount == null || amount.compareTo(ZERO) <= 0) {
            throw new IllegalArgumentException("Amount must be positive");
        }
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public User getUser() {
        return user;
    }

    public void setUser(User user) {
        this.user = user;
    }

    public BigDecimal getBalance() {
        return balance;
    }

    public void setBalance(BigDecimal balance) {
        this.balance = balance;
    }

    public BigDecimal getLockedBalance() {
        return lockedBalance;
    }

    public void setLockedBalance(BigDecimal lockedBalance) {
        this.lockedBalance = lockedBalance;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }
}
