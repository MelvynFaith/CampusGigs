package com.campusgigs.service.ranking;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Task;
import java.util.List;

public interface BidRankingStrategy {

    List<Bid> rank(List<Bid> bids, Task task);
}
