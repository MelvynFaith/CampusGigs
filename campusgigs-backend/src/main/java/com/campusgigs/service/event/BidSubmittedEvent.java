package com.campusgigs.service.event;

import com.campusgigs.domain.Bid;
import org.springframework.context.ApplicationEvent;

public class BidSubmittedEvent extends ApplicationEvent {

    private final Bid bid;

    public BidSubmittedEvent(Object source, Bid bid) {
        super(source);
        this.bid = bid;
    }

    public Bid getBid() {
        return bid;
    }
}
