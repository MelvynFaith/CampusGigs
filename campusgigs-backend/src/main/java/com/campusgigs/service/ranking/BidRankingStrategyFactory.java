package com.campusgigs.service.ranking;

import com.campusgigs.domain.enums.RankingStrategy;
import java.util.Map;
import org.springframework.stereotype.Component;

@Component
public class BidRankingStrategyFactory {

    private final Map<RankingStrategy, BidRankingStrategy> strategies;

    public BidRankingStrategyFactory(
            ScoreWeightedStrategy scoreWeightedStrategy,
            PriceFirstStrategy priceFirstStrategy,
            ReputationFirstStrategy reputationFirstStrategy) {
        this.strategies = Map.of(
                RankingStrategy.SCORE_WEIGHTED, scoreWeightedStrategy,
                RankingStrategy.PRICE_FIRST, priceFirstStrategy,
                RankingStrategy.REPUTATION_FIRST, reputationFirstStrategy);
    }

    public BidRankingStrategy getStrategy(RankingStrategy type) {
        return strategies.getOrDefault(
                type,
                strategies.get(RankingStrategy.SCORE_WEIGHTED));
    }
}
