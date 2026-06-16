package com.campusgigs.service.ranking;

import com.campusgigs.domain.Bid;
import com.campusgigs.domain.Task;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Comparator;
import java.util.List;
import org.springframework.stereotype.Component;

@Component
public class PriceFirstStrategy implements BidRankingStrategy {

    @Override
    public List<Bid> rank(List<Bid> bids, Task task) {
        if (bids.isEmpty()) {
            return bids;
        }

        BigDecimal minAmount = bids.stream()
                .map(Bid::getAmount)
                .min(BigDecimal::compareTo)
                .orElseThrow();
        BigDecimal maxAmount = bids.stream()
                .map(Bid::getAmount)
                .max(BigDecimal::compareTo)
                .orElseThrow();

        bids.forEach(bid -> bid.setBidScore(priceScore(bid.getAmount(), minAmount, maxAmount)));
        bids.sort(Comparator
                .comparing(Bid::getAmount)
                .thenComparing(Bid::getEstimatedDays));
        return bids;
    }

    private BigDecimal priceScore(BigDecimal amount, BigDecimal minAmount, BigDecimal maxAmount) {
        if (maxAmount.compareTo(minAmount) == 0) {
            return BigDecimal.ONE.setScale(5, RoundingMode.HALF_UP);
        }
        double range = maxAmount.subtract(minAmount).doubleValue();
        double score = 1.0 - (amount.subtract(minAmount).doubleValue() / range);
        return BigDecimal.valueOf(score).setScale(5, RoundingMode.HALF_UP);
    }
}
