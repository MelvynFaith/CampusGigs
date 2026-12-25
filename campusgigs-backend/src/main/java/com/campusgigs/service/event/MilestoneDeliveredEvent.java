package com.campusgigs.service.event;

import com.campusgigs.domain.Contract;
import com.campusgigs.domain.Milestone;
import org.springframework.context.ApplicationEvent;

/** A milestone was delivered while later ones are still open. */
public class MilestoneDeliveredEvent extends ApplicationEvent {

    private final Contract contract;
    private final Milestone milestone;

    public MilestoneDeliveredEvent(
            Object source,
            Contract contract,
            Milestone milestone) {
        super(source);
        this.contract = contract;
        this.milestone = milestone;
    }

    public Contract getContract() {
        return contract;
    }

    public Milestone getMilestone() {
        return milestone;
    }
}
