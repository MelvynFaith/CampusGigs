package com.campusgigs.service.event;

import com.campusgigs.domain.Dispute;
import org.springframework.context.ApplicationEvent;

public class DisputeRaisedEvent extends ApplicationEvent {

    private final Dispute dispute;

    public DisputeRaisedEvent(Object source, Dispute dispute) {
        super(source);
        this.dispute = dispute;
    }

    public Dispute getDispute() {
        return dispute;
    }
}
