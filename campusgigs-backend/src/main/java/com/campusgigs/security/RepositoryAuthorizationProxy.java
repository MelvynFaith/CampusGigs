package com.campusgigs.security;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Dispute;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.RoleName;
import com.campusgigs.exception.ForbiddenException;
import com.campusgigs.exception.ResourceNotFoundException;
import com.campusgigs.exception.UnauthorizedException;
import com.campusgigs.repository.ContractRepository;
import com.campusgigs.repository.DisputeRepository;
import com.campusgigs.repository.UserRepository;
import java.util.UUID;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class RepositoryAuthorizationProxy implements ResourceAccessPolicy {

    private final UserRepository userRepository;
    private final ContractRepository contractRepository;
    private final DisputeRepository disputeRepository;

    public RepositoryAuthorizationProxy(
            UserRepository userRepository,
            ContractRepository contractRepository,
            DisputeRepository disputeRepository) {
        this.userRepository = userRepository;
        this.contractRepository = contractRepository;
        this.disputeRepository = disputeRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public UUID currentUserId() {
        return currentUser().getId();
    }

    @Override
    @Transactional(readOnly = true)
    public boolean isAdmin() {
        return hasRole(currentUser(), RoleName.ROLE_ADMIN);
    }

    @Override
    @Transactional(readOnly = true)
    public void requireAdmin() {
        if (!isAdmin()) {
            throw new ForbiddenException("Admin role required");
        }
    }

    @Override
    @Transactional(readOnly = true)
    public void requireContractParticipant(UUID contractId) {
        User user = currentUser();
        Contract contract = contract(contractId);
        if (!isClient(contract, user.getId()) && !isFreelancer(contract, user.getId()) && !hasRole(user, RoleName.ROLE_ADMIN)) {
            throw new ForbiddenException("User is not authorized for this contract");
        }
    }

    @Override
    @Transactional(readOnly = true)
    public void requireContractClient(UUID contractId) {
        User user = currentUser();
        Contract contract = contract(contractId);
        if (!isClient(contract, user.getId())) {
            throw new ForbiddenException("Client ownership required");
        }
    }

    @Override
    @Transactional(readOnly = true)
    public void requireContractFreelancer(UUID contractId) {
        User user = currentUser();
        Contract contract = contract(contractId);
        if (!isFreelancer(contract, user.getId())) {
            throw new ForbiddenException("Freelancer ownership required");
        }
    }

    @Override
    @Transactional(readOnly = true)
    public void requireDisputeParticipant(UUID disputeId) {
        User user = currentUser();
        Dispute dispute = disputeRepository.findById(disputeId)
                .orElseThrow(() -> new ResourceNotFoundException("Dispute not found: " + disputeId));
        Contract contract = contract(dispute.getContractId());
        if (!isClient(contract, user.getId())
                && !isFreelancer(contract, user.getId())
                && !hasRole(user, RoleName.ROLE_ADMIN)) {
            throw new ForbiddenException("User is not authorized for this dispute");
        }
    }

    private User currentUser() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new UnauthorizedException("Authentication required");
        }
        return userRepository.findByEmail(authentication.getName())
                .or(() -> userRepository.findByUsername(authentication.getName()))
                .orElseThrow(() -> new UnauthorizedException("Authenticated user not found"));
    }

    private Contract contract(UUID contractId) {
        return contractRepository.findById(contractId)
                .orElseThrow(() -> new ResourceNotFoundException("Contract not found: " + contractId));
    }

    private boolean isClient(Contract contract, UUID userId) {
        return contract.getClient().getId().equals(userId);
    }

    private boolean isFreelancer(Contract contract, UUID userId) {
        return contract.getFreelancer().getId().equals(userId);
    }

    private boolean hasRole(User user, RoleName roleName) {
        return user.getRoles().stream().anyMatch(role -> role.getName() == roleName);
    }
}
