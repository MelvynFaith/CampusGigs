package com.campusgigs.service.event.listeners;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.service.UserService;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class ReputationListener {

    private final UserRepository userRepository;
    private final UserService userService;

    public ReputationListener(
            UserRepository userRepository,
            UserService userService) {
        this.userRepository = userRepository;
        this.userService = userService;
    }

    @EventListener
    public void onContractCompleted(ContractStatusChangedEvent event) {
        if (event.getNewStatus() != TaskStatus.COMPLETED) {
            return;
        }

        Contract contract = event.getContract();
        User freelancer = contract.getFreelancer();
        freelancer.setTotalCompletedTasks(freelancer.getTotalCompletedTasks() + 1);
        userRepository.save(freelancer);

        userService.recomputeReputationScore(freelancer.getId());
        userService.recomputeReputationScore(contract.getClient().getId());
    }
}
