package com.campusgigs.dto.response;

import com.campusgigs.domain.Wallet;
import java.math.BigDecimal;
import java.util.UUID;

public record WalletResponse(
        UUID id,
        UUID userId,
        BigDecimal balance,
        BigDecimal lockedBalance,
        BigDecimal availableBalance,
        BigDecimal pendingRelease) {

    public static WalletResponse from(Wallet wallet, BigDecimal pendingRelease) {
        return new WalletResponse(
                wallet.getId(),
                wallet.getUser().getId(),
                wallet.getBalance(),
                wallet.getLockedBalance(),
                wallet.getAvailableBalance(),
                pendingRelease == null ? BigDecimal.ZERO : pendingRelease);
    }
}
