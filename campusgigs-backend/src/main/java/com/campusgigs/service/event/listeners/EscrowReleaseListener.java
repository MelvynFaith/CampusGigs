package com.campusgigs.service.event.listeners;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.enums.TaskStatus;
import com.campusgigs.service.event.ContractStatusChangedEvent;
import java.lang.reflect.Method;
import org.springframework.context.ApplicationContext;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Component
public class EscrowReleaseListener {

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
@Transactional(propagation = Propagation.REQUIRES_NEW)  
public void onContractCompleted(ContractStatusChangedEvent event) {
    if (event.getNewStatus() == TaskStatus.COMPLETED) {
        invokeEscrow("releaseAll", Contract.class, event.getContract());
    }
}

    private final ApplicationContext applicationContext;

    public EscrowReleaseListener(ApplicationContext applicationContext) {
        this.applicationContext = applicationContext;
    }

    private void invokeEscrow(String methodName, Class<?> parameterType, Object argument) {
        invokeEscrow(methodName, new Class<?>[] {parameterType}, argument);
    }

    private void invokeEscrow(
            String methodName,
            Class<?>[] parameterTypes,
            Object... arguments) {
        if (!applicationContext.containsBean("escrowFacade")) {
            return;
        }
        try {
            Object escrowFacade = applicationContext.getBean("escrowFacade");
            Method method = escrowFacade.getClass().getMethod(methodName, parameterTypes);
            method.invoke(escrowFacade, arguments);
        } catch (ReflectiveOperationException exception) {
            throw new IllegalStateException(
                    "Unable to invoke escrow release",
                    exception);
        }
    }
}
