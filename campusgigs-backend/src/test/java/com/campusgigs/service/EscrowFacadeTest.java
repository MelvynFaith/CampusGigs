package com.campusgigs.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.EscrowLock;
import com.campusgigs.domain.Milestone;
import com.campusgigs.domain.Task;
import com.campusgigs.domain.User;
import com.campusgigs.domain.Wallet;
import com.campusgigs.domain.enums.EscrowStatus;
import com.campusgigs.exception.InsufficientFundsException;
import com.campusgigs.exception.InvalidRequestException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.repository.EscrowLockRepository;
import com.campusgigs.repository.MilestoneRepository;
import com.campusgigs.repository.WalletRepository;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class EscrowFacadeTest {

    @Mock
    private WalletRepository walletRepository;

    @Mock
    private EscrowLockRepository escrowLockRepository;

    @Mock
    private MilestoneRepository milestoneRepository;

    @InjectMocks
    private EscrowFacade escrowFacade;

    @Test
    void lockForContract_whenClientHasFunds_thenLocksEscrow() {
        Contract contract = contract(new BigDecimal("100.00"));
        Wallet clientWallet = wallet(contract.getClient(), "150.00", "0.00");
        when(walletRepository.findByUserIdWithLock(contract.getClient().getId()))
                .thenReturn(Optional.of(clientWallet));

        escrowFacade.lockForContract(contract);

        assertThat(clientWallet.getLockedBalance()).isEqualByComparingTo("100.00");
        verify(escrowLockRepository).save(any(EscrowLock.class));
    }

    @Test
    void lockForContract_whenFundsInsufficient_thenThrowsException() {
        Contract contract = contract(new BigDecimal("100.00"));
        Wallet clientWallet = wallet(contract.getClient(), "50.00", "0.00");
        when(walletRepository.findByUserIdWithLock(contract.getClient().getId()))
                .thenReturn(Optional.of(clientWallet));

        assertThatThrownBy(() -> escrowFacade.lockForContract(contract))
                .isInstanceOf(InsufficientFundsException.class);
    }

    @Test
    void releaseAll_whenEscrowHasRemainingAmount_thenTransfersToFreelancer() {
        Contract contract = contract(new BigDecimal("100.00"));
        EscrowLock lock = lock(contract, "100.00", "0.00");
        Wallet clientWallet = wallet(contract.getClient(), "100.00", "100.00");
        Wallet freelancerWallet = wallet(contract.getFreelancer(), "10.00", "0.00");
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.of(lock));
        when(walletRepository.findByUserIdWithLock(contract.getClient().getId())).thenReturn(Optional.of(clientWallet));
        when(walletRepository.findByUserIdWithLock(contract.getFreelancer().getId())).thenReturn(Optional.of(freelancerWallet));

        escrowFacade.releaseAll(contract);

        assertThat(clientWallet.getBalance()).isEqualByComparingTo("0.00");
        assertThat(freelancerWallet.getBalance()).isEqualByComparingTo("110.00");
        assertThat(lock.getStatus()).isEqualTo(EscrowStatus.RELEASED);
    }

    @Test
    void releaseAll_whenEscrowMissing_thenThrowsException() {
        Contract contract = contract(new BigDecimal("100.00"));
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.empty());

        assertThatThrownBy(() -> escrowFacade.releaseAll(contract))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void releaseToFreelancer_whenMilestoneAccepted_thenReleasesMilestoneAmount() {
        Contract contract = contract(new BigDecimal("100.00"));
        Milestone milestone = milestone(contract, 40);
        EscrowLock lock = lock(contract, "100.00", "0.00");
        Wallet clientWallet = wallet(contract.getClient(), "100.00", "100.00");
        Wallet freelancerWallet = wallet(contract.getFreelancer(), "0.00", "0.00");
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.of(lock));
        when(walletRepository.findByUserIdWithLock(contract.getClient().getId())).thenReturn(Optional.of(clientWallet));
        when(walletRepository.findByUserIdWithLock(contract.getFreelancer().getId())).thenReturn(Optional.of(freelancerWallet));

        escrowFacade.releaseToFreelancer(contract, milestone);

        assertThat(freelancerWallet.getBalance()).isEqualByComparingTo("40.00");
        assertThat(lock.getStatus()).isEqualTo(EscrowStatus.PARTIALLY_RELEASED);
        verify(milestoneRepository).allMilestonesAccepted(contract.getId());
    }

    @Test
    void releaseToFreelancer_whenWalletMissing_thenThrowsException() {
        Contract contract = contract(new BigDecimal("100.00"));
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.of(lock(contract, "100.00", "0.00")));
        when(walletRepository.findByUserIdWithLock(any())).thenReturn(Optional.empty());

        assertThatThrownBy(() -> escrowFacade.releaseToFreelancer(contract, milestone(contract, 40)))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void refundToClient_whenEscrowHasRemainingAmount_thenUnlocksClientFunds() {
        Contract contract = contract(new BigDecimal("100.00"));
        EscrowLock lock = lock(contract, "100.00", "0.00");
        Wallet clientWallet = wallet(contract.getClient(), "100.00", "100.00");
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.of(lock));
        when(walletRepository.findByUserIdWithLock(contract.getClient().getId())).thenReturn(Optional.of(clientWallet));

        escrowFacade.refundToClient(contract);

        assertThat(clientWallet.getLockedBalance()).isEqualByComparingTo("0.00");
        assertThat(lock.getStatus()).isEqualTo(EscrowStatus.REFUNDED);
    }

    @Test
    void refundToClient_whenEscrowMissing_thenThrowsException() {
        Contract contract = contract(new BigDecimal("100.00"));
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.empty());

        assertThatThrownBy(() -> escrowFacade.refundToClient(contract))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    void partialSettle_whenAmountValid_thenSplitsRemainingFunds() {
        Contract contract = contract(new BigDecimal("100.00"));
        EscrowLock lock = lock(contract, "100.00", "0.00");
        Wallet clientWallet = wallet(contract.getClient(), "100.00", "100.00");
        Wallet freelancerWallet = wallet(contract.getFreelancer(), "0.00", "0.00");
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.of(lock));
        when(walletRepository.findByUserIdWithLock(contract.getClient().getId())).thenReturn(Optional.of(clientWallet));
        when(walletRepository.findByUserIdWithLock(contract.getFreelancer().getId())).thenReturn(Optional.of(freelancerWallet));

        escrowFacade.partialSettle(contract, new BigDecimal("40.00"));

        assertThat(clientWallet.getBalance()).isEqualByComparingTo("60.00");
        assertThat(freelancerWallet.getBalance()).isEqualByComparingTo("40.00");
        assertThat(clientWallet.getLockedBalance()).isEqualByComparingTo("0.00");
    }

    @Test
    void partialSettle_whenAmountExceedsRemaining_thenThrowsException() {
        Contract contract = contract(new BigDecimal("100.00"));
        when(escrowLockRepository.findByContractIdForUpdate(contract.getId())).thenReturn(Optional.of(lock(contract, "100.00", "0.00")));

        assertThatThrownBy(() -> escrowFacade.partialSettle(contract, new BigDecimal("150.00")))
                .isInstanceOf(InvalidRequestException.class);
    }

    private User user(String username) {
        User user = new User();
        user.setId(UUID.randomUUID());
        user.setUsername(username);
        return user;
    }

    private Contract contract(BigDecimal amount) {
        User client = user("client");
        User freelancer = user("freelancer");
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setClient(client);
        task.setTitle("Task");
        Contract contract = new Contract();
        contract.setId(UUID.randomUUID());
        contract.setTask(task);
        contract.setClient(client);
        contract.setFreelancer(freelancer);
        contract.setAgreedAmount(amount);
        contract.setDeadline(Instant.now().plusSeconds(3600));
        return contract;
    }

    private Wallet wallet(User user, String balance, String lockedBalance) {
        Wallet wallet = new Wallet();
        wallet.setId(UUID.randomUUID());
        wallet.setUser(user);
        wallet.setBalance(new BigDecimal(balance));
        wallet.setLockedBalance(new BigDecimal(lockedBalance));
        return wallet;
    }

    private EscrowLock lock(Contract contract, String total, String released) {
        EscrowLock lock = new EscrowLock();
        lock.setId(UUID.randomUUID());
        lock.setContract(contract);
        lock.setTotalAmount(new BigDecimal(total));
        lock.setReleasedAmount(new BigDecimal(released));
        lock.setStatus(EscrowStatus.LOCKED);
        return lock;
    }

    private Milestone milestone(Contract contract, int percentage) {
        Milestone milestone = new Milestone();
        milestone.setId(UUID.randomUUID());
        milestone.setContract(contract);
        milestone.setPercentage(percentage);
        return milestone;
    }
}
