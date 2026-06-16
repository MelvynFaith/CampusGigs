package com.campusgigs.service.event.listeners;

import com.campusgigs.service.event.RevisionLimitReachedEvent;
import java.lang.reflect.Method;
import java.util.UUID;
import org.springframework.context.ApplicationContext;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class DisputeCreationListener {

    private final ApplicationContext applicationContext;

    public DisputeCreationListener(ApplicationContext applicationContext) {
        this.applicationContext = applicationContext;
    }

    @EventListener
    public void onRevisionLimitReached(RevisionLimitReachedEvent event) {
        if (!applicationContext.containsBean("disputeService")) {
            return;
        }
        try {
            Object disputeService = applicationContext.getBean("disputeService");
            Method method = disputeService.getClass()
                    .getMethod("raiseDispute", UUID.class, UUID.class, String.class);
            method.invoke(
                    disputeService,
                    event.getContract().getId(),
                    event.getRaisedByUserId(),
                    event.getReason());
        } catch (ReflectiveOperationException exception) {
            throw new IllegalStateException(
                    "Unable to raise revision-limit dispute",
                    exception);
        }
    }
}
