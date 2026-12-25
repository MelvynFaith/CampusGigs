package com.campusgigs.service;

import com.campusgigs.domain.Wallet;
import com.campusgigs.dto.request.TopUpRequest;
import com.campusgigs.dto.response.WalletResponse;
import com.campusgigs.exception.InsufficientFundsException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.WalletRepository;
import com.campusgigs.security.ResourceAccessPolicy;
import java.math.BigDecimal;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class WalletService {

    private final WalletRepository walletRepository;
    private final ContractRepository contractRepository;
    private final ResourceAccessPolicy authProxy;

    public WalletService(
            WalletRepository walletRepository,
            ContractRepository contractRepository,
            ResourceAccessPolicy authProxy) {
        this.walletRepository = walletRepository;
        this.contractRepository = contractRepository;
        this.authProxy = authProxy;
    }

    @Transactional(readOnly = true)
    public WalletResponse getMyWallet() {
        return response(currentWallet());
    }

    @Transactional
    public WalletResponse topUp(TopUpRequest request) {
        Wallet wallet = lockCurrentWallet();
        wallet.addBalance(request.amount());
        return response(walletRepository.save(wallet));
    }

    @Transactional
    public WalletResponse withdraw(TopUpRequest request) {
        Wallet wallet = lockCurrentWallet();
        if (wallet.getAvailableBalance().compareTo(request.amount()) < 0) {
            throw new InsufficientFundsException("Insufficient available balance");
        }
        wallet.deductBalance(request.amount());
        return response(walletRepository.save(wallet));
    }

    // Pending release is what the freelancer is owed from active escrow, not
    // their own locked funds (escrow locks the client wallet, never theirs).
    private WalletResponse response(Wallet wallet) {
        BigDecimal pendingRelease = contractRepository
                .sumPendingReleaseForFreelancer(wallet.getUser().getId());
        return WalletResponse.from(wallet, pendingRelease);
    }

    private Wallet lockCurrentWallet() {
        return walletRepository.findByUserIdWithLock(authProxy.currentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("Wallet not found"));
    }

    private Wallet currentWallet() {
        return walletRepository.findByUserId(authProxy.currentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("Wallet not found"));
    }
}
