package com.campusgigs.service.event;

import com.campusgigs.domain.Contract;
import org.springframework.context.ApplicationEvent;

public class RevisionRequestedEvent extends ApplicationEvent {

    private final Contract contract;
    private final String reason;

    public RevisionRequestedEvent(Object source, Contract contract, String reason) {
        super(source);
        this.contract = contract;
        this.reason = reason;
    }

    public Contract getContract() {
        return contract;
    }

    public String getReason() {
        return reason;
    }
}
