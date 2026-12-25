package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.User;
import com.campusgigs.domain.Wallet;
import com.campusgigs.dto.request.TopUpRequest;
import com.campusgigs.dto.response.WalletResponse;
import com.campusgigs.exception.InsufficientFundsException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.WalletRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class WalletServiceTest {

    @Mock
    private WalletRepository walletRepository;

    @Mock
    private ResourceAccessPolicy authProxy;

    @Mock
    private ContractRepository contractRepository;

    @InjectMocks
    private WalletService walletService;

    @Test
    void getMyWallet_whenWalletExists_thenReturnsWallet() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(walletRepository.findByUserId(userId)).thenReturn(Optional.of(wallet(userId, "50.00")));

        WalletResponse response = walletService.getMyWallet();

        assertThat(response.balance()).isEqualByComparingTo("50.00");
    }

    @Test
    void getMyWallet_whenWalletMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(walletRepository.findByUserId(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> walletService.getMyWallet())
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void topUp_whenAmountValid_thenAddsBalance() {
        UUID userId = UUID.randomUUID();
        Wallet wallet = wallet(userId, "50.00");
        when(authProxy.currentUserId()).thenReturn(userId);
        when(walletRepository.findByUserIdWithLock(userId)).thenReturn(Optional.of(wallet));
        when(walletRepository.save(wallet)).thenReturn(wallet);

        WalletResponse response = walletService.topUp(new TopUpRequest(new BigDecimal("25.00")));

        assertThat(response.balance()).isEqualByComparingTo("75.00");
        verify(walletRepository).save(wallet);
    }

    @Test
    void topUp_whenWalletMissing_thenThrowsException() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(walletRepository.findByUserIdWithLock(userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> walletService.topUp(new TopUpRequest(new BigDecimal("25.00"))))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    private Wallet wallet(UUID userId, String balance) {
        User user = new User();
        user.setId(userId);
        Wallet wallet = new Wallet();
        wallet.setId(UUID.randomUUID());
        wallet.setUser(user);
        wallet.setBalance(new BigDecimal(balance));
        wallet.setLockedBalance(BigDecimal.ZERO);
        return wallet;
    }

    @Test
    void withdraw_whenAmountExceedsAvailable_thenThrowsInsufficientFunds() {
        UUID userId = UUID.randomUUID();
        when(authProxy.currentUserId()).thenReturn(userId);
        when(walletRepository.findByUserIdWithLock(userId))
                .thenReturn(Optional.of(wallet(userId, "50.00")));

        assertThatThrownBy(() -> walletService.withdraw(new TopUpRequest(new BigDecimal("50.01"))))
                .isInstanceOf(InsufficientFundsException.class);
    }
}
