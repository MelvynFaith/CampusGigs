package com.campusgigs.service;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.Wallet;
import com.campusgigs.domain.enums.EscrowStatus;
import com.campusgigs.exception.InsufficientFundsException;
import com.campusgigs.exception.InvalidRequestException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.EscrowLockRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.WalletRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.UUID;
import java.util.stream.Stream;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class EscrowFacade {

    private final WalletRepository walletRepository;
    private final EscrowLockRepository escrowLockRepository;
    private final MilestoneRepository milestoneRepository;

    public EscrowFacade(
            WalletRepository walletRepository,
            EscrowLockRepository escrowLockRepository,
            MilestoneRepository milestoneRepository) {
        this.walletRepository = walletRepository;
        this.escrowLockRepository = escrowLockRepository;
        this.milestoneRepository = milestoneRepository;
    }

    @Transactional
    public void lockForContract(Contract contract) {
        Wallet clientWallet = getWalletWithLock(contract.getClient().getId());
        BigDecimal amount = contract.getAgreedAmount();

        if (clientWallet.getBalance().compareTo(amount) < 0
                || clientWallet.getAvailableBalance().compareTo(amount) < 0) {
            throw new InsufficientFundsException(
                    "Insufficient balance to lock escrow");
        }

        clientWallet.lockFunds(amount);
        walletRepository.save(clientWallet);

        EscrowLock lock = new EscrowLock();
        lock.setContract(contract);
        lock.setWallet(clientWallet);
        lock.setTotalAmount(amount);
        lock.setStatus(EscrowStatus.LOCKED);
        escrowLockRepository.save(lock);
    }

    @Transactional
    public void releaseAll(Contract contract) {
        EscrowLock lock = getEscrowLock(contract.getId());
        BigDecimal amount = lock.getRemainingAmount();
        if (amount.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }

        lockWalletsInOrder(contract);
        Wallet clientWallet = getWalletWithLock(contract.getClient().getId());
        Wallet freelancerWallet = getWalletWithLock(contract.getFreelancer().getId());

        transferLockedFunds(clientWallet, freelancerWallet, amount);
        lock.recordRelease(amount);
        lock.setStatus(EscrowStatus.RELEASED);

        walletRepository.save(clientWallet);
        walletRepository.save(freelancerWallet);
        escrowLockRepository.save(lock);
    }

    @Transactional
    public void releaseToFreelancer(Contract contract, Milestone milestone) {
        releaseToFreelancer(contract, payoutFor(contract, milestone));
        milestoneRepository.allMilestonesAccepted(contract.getId());
    }

    @Transactional
    public void releaseToFreelancer(Contract contract, BigDecimal amount) {
        EscrowLock lock = getEscrowLock(contract.getId());
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }
        BigDecimal releaseAmount = amount.min(lock.getRemainingAmount());
        if (releaseAmount.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }

        lockWalletsInOrder(contract);
        Wallet clientWallet = getWalletWithLock(contract.getClient().getId());
        Wallet freelancerWallet = getWalletWithLock(contract.getFreelancer().getId());

        transferLockedFunds(clientWallet, freelancerWallet, releaseAmount);
        lock.recordRelease(releaseAmount);
        lock.setStatus(lock.getRemainingAmount().compareTo(BigDecimal.ZERO) == 0
                ? EscrowStatus.RELEASED
                : EscrowStatus.PARTIALLY_RELEASED);

        walletRepository.save(clientWallet);
        walletRepository.save(freelancerWallet);
        escrowLockRepository.save(lock);
    }

    private BigDecimal payoutFor(Contract contract, Milestone milestone) {
        return contract.getAgreedAmount()
                .multiply(BigDecimal.valueOf(milestone.getPercentage()))
                .divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
    }

    @Transactional
    public void refundToClient(Contract contract) {
        EscrowLock lock = getEscrowLock(contract.getId());
        BigDecimal amount = lock.getRemainingAmount();
        if (amount.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }

        Wallet clientWallet = getWalletWithLock(contract.getClient().getId());

        clientWallet.unlockFunds(amount);
        lock.recordRelease(amount);
        lock.setStatus(EscrowStatus.REFUNDED);

        walletRepository.save(clientWallet);
        escrowLockRepository.save(lock);
    }

    @Transactional
    public void partialSettle(Contract contract, BigDecimal freelancerAmount) {
        EscrowLock lock = getEscrowLock(contract.getId());
        BigDecimal remainingAmount = lock.getRemainingAmount();
        if (freelancerAmount == null
                || freelancerAmount.compareTo(BigDecimal.ZERO) < 0
                || freelancerAmount.compareTo(remainingAmount) > 0) {
            throw new InvalidRequestException(
                    "Freelancer settlement amount must be between zero and escrow remaining amount");
        }

        lockWalletsInOrder(contract);
        Wallet clientWallet = getWalletWithLock(contract.getClient().getId());
        Wallet freelancerWallet = getWalletWithLock(contract.getFreelancer().getId());

        if (freelancerAmount.compareTo(BigDecimal.ZERO) > 0) {
            transferLockedFunds(clientWallet, freelancerWallet, freelancerAmount);
            lock.recordRelease(freelancerAmount);
        }

        BigDecimal refundAmount = remainingAmount.subtract(freelancerAmount);
        if (refundAmount.compareTo(BigDecimal.ZERO) > 0) {
            clientWallet.unlockFunds(refundAmount);
            lock.recordRelease(refundAmount);
        }
        lock.setStatus(EscrowStatus.PARTIALLY_RELEASED);

        walletRepository.save(clientWallet);
        walletRepository.save(freelancerWallet);
        escrowLockRepository.save(lock);
    }

    private void transferLockedFunds(
            Wallet clientWallet,
            Wallet freelancerWallet,
            BigDecimal amount) {
        clientWallet.unlockFunds(amount);
        clientWallet.deductBalance(amount);
        freelancerWallet.addBalance(amount);
    }

    // Two contracts can pair the same users in opposite roles. A fixed lock order
    // keeps their payouts from deadlocking.
    private void lockWalletsInOrder(Contract contract) {
        Stream.of(contract.getClient().getId(), contract.getFreelancer().getId())
                .sorted()
                .forEach(this::getWalletWithLock);
    }

    private Wallet getWalletWithLock(UUID userId) {
        return walletRepository.findByUserIdWithLock(userId)
                .orElseThrow(() -> new ResourceNotFoundException(
                        "Wallet not found for user: " + userId));
    }

    private EscrowLock getEscrowLock(UUID contractId) {
        return escrowLockRepository.findByContractIdForUpdate(contractId)
                .orElseThrow(() -> new ResourceNotFoundException(
                        "Escrow lock not found for contract: " + contractId));
    }
}
