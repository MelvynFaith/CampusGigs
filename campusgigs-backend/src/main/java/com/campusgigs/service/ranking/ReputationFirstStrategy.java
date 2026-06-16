package com.campusgigs.service.ranking;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Task;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Comparator;
import java.util.List;
import org.springframework.stereotype.Component;

@Component
public class ReputationFirstStrategy implements BidRankingStrategy {

    @Override
    public List<Bid> rank(List<Bid> bids, Task task) {
        bids.forEach(bid -> bid.setBidScore(reputationScore(bid)));
        bids.sort(Comparator
                .comparing((Bid bid) -> bid.getFreelancer().getReputationScore())
                .reversed()
                .thenComparing(Bid::getAmount));
        return bids;
    }

    private BigDecimal reputationScore(Bid bid) {
        BigDecimal reputation = bid.getFreelancer().getReputationScore();
        if (reputation == null) {
            return BigDecimal.ZERO.setScale(5, RoundingMode.HALF_UP);
        }
        double normalized = Math.min(1.0, Math.max(0.0, (reputation.doubleValue() - 1.0) / 4.0));
        return BigDecimal.valueOf(normalized).setScale(5, RoundingMode.HALF_UP);
    }
}
