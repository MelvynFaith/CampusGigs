package com.campusgigs.security;

import java.util.UUID;

public interface ResourceAccessPolicy {

    UUID currentUserId();

    boolean isAdmin();

    void requireAdmin();

    void requireContractParticipant(UUID contractId);

    void requireContractClient(UUID contractId);

    void requireContractFreelancer(UUID contractId);

    void requireDisputeParticipant(UUID disputeId);
}
