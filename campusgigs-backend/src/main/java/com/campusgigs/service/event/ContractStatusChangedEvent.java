package com.campusgigs.service.event;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.enums.TaskStatus;
import org.springframework.context.ApplicationEvent;

public class ContractStatusChangedEvent extends ApplicationEvent {

    private final Contract contract;
    private final TaskStatus oldStatus;
    private final TaskStatus newStatus;

    public ContractStatusChangedEvent(
            Object source,
            Contract contract,
            TaskStatus oldStatus,
            TaskStatus newStatus) {
        super(source);
        this.contract = contract;
        this.oldStatus = oldStatus;
        this.newStatus = newStatus;
    }

    public Contract getContract() {
        return contract;
    }

    public TaskStatus getOldStatus() {
        return oldStatus;
    }

    public TaskStatus getNewStatus() {
        return newStatus;
    }
}
