package com.campusgigs.service.event.listeners;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.repository.UserRepository;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import java.lang.reflect.Method;
import java.util.UUID;
import org.springframework.context.ApplicationContext;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class ReputationListener {

    private final UserRepository userRepository;
    private final ApplicationContext applicationContext;

    public ReputationListener(
            UserRepository userRepository,
            ApplicationContext applicationContext) {
        this.userRepository = userRepository;
        this.applicationContext = applicationContext;
    }

    @EventListener
    public void onContractCompleted(ContractStatusChangedEvent event) {
        if (event.getNewStatus() != TaskStatus.COMPLETED) {
            return;
        }

        Contract contract = event.getContract();
        User freelancer = contract.getFreelancer();
        incrementCompletedTasks(freelancer);
        userRepository.save(freelancer);

        recomputeReputationScore(freelancer.getId());
        recomputeReputationScore(contract.getClient().getId());
    }

    private void incrementCompletedTasks(User freelancer) {
        try {
            Method method = freelancer.getClass().getMethod("incrementCompletedTasks");
            method.invoke(freelancer);
        } catch (ReflectiveOperationException exception) {
            freelancer.setTotalCompletedTasks(freelancer.getTotalCompletedTasks() + 1);
        }
    }

    private void recomputeReputationScore(UUID userId) {
        if (!applicationContext.containsBean("userService")) {
            return;
        }
        try {
            Object userService = applicationContext.getBean("userService");
            Method method = userService.getClass()
                    .getMethod("recomputeReputationScore", UUID.class);
            method.invoke(userService, userId);
        } catch (ReflectiveOperationException exception) {
            throw new IllegalStateException(
                    "Unable to recompute reputation score",
                    exception);
        }
    }
}
