package com.campusgigs.service.event;

import com.campusgigs.domain.Contract;
import java.util.UUID;
import org.springframework.context.ApplicationEvent;

public class RevisionLimitReachedEvent extends ApplicationEvent {

    private final Contract contract;
    private final UUID raisedByUserId;
    private final String reason;

    public RevisionLimitReachedEvent(
            Object source,
            Contract contract,
            UUID raisedByUserId,
            String reason) {
        super(source);
        this.contract = contract;
        this.raisedByUserId = raisedByUserId;
        this.reason = reason;
    }

    public Contract getContract() {
        return contract;
    }

    public UUID getRaisedByUserId() {
        return raisedByUserId;
    }

    public String getReason() {
        return reason;
    }
}
