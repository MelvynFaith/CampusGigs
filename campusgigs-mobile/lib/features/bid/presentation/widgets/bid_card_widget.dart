import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/bid_entity.dart';

/// Ranked bid card: freelancer identity + headline MATCH score, proposal, and an
/// inset score well. `bidScore` is the rolled-up weighted score (40% price · 35%
/// reputation · 25% completion); the weights are surfaced so ranking stays
/// legible. Shortlisted bids get a lime ring.
final class BidCardWidget extends StatelessWidget {
  final BidEntity bid;
  final bool isShortlisted;
  final VoidCallback? onSelect;

  const BidCardWidget({
    required this.bid,
    required this.isShortlisted,
    this.onSelect,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final match = (bid.bidScore.clamp(0, 1) * 100).round();
    final reputationPct = (bid.freelancerReputation / 5 * 100).clamp(0, 100);

    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: isShortlisted ? AppColors.limeDeep : null,
      borderWidth: isShortlisted ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CgAvatar(
                bid.freelancerName,
                size: 42,
                ring: isShortlisted,
                imageUrl: bid.freelancerImageUrl,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: GestureDetector(
                            onTap: bid.freelancerId.isEmpty
                                ? null
                                : () => context.push(
                                      RouteConstants.profile
                                          .replaceFirst(':id', bid.freelancerId),
                                    ),
                            child: Text(
                              bid.freelancerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ),
                        if (isShortlisted) ...[
                          const SizedBox(width: 7),
                          AppChip('Top match',
                              tiny: true, background: AppColors.lime),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        CgStars(bid.freelancerReputation, size: 12),
                        Text(
                          ' · ${bid.estimatedDays} days',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(bid.amount, size: 20),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text('MATCH', style: AppTextStyles.eyebrow),
                      const SizedBox(width: 4),
                      Text(
                        '$match',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isShortlisted
                              ? AppColors.limeDeep
                              : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            bid.proposal.isEmpty ? 'No proposal yet.' : bid.proposal,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.sub.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
            decoration: BoxDecoration(
              color: AppColors.screen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _scoreRow('Match score', match.toDouble()),
                const SizedBox(height: 7),
                _scoreRow('Reputation', reputationPct.toDouble()),
                const SizedBox(height: 9),
                Text(
                  '40% price · 35% reputation · 25% completion',
                  style: AppTextStyles.micro.copyWith(color: AppColors.text3),
                ),
              ],
            ),
          ),
          if (onSelect != null) ...[
            const SizedBox(height: 14),
            CgButton.lime(
              label: 'Select this bid',
              trailingIcon: Icons.check_circle_outline_rounded,
              onPressed: onSelect,
            ),
          ],
        ],
      ),
    );
  }

  Widget _scoreRow(String label, double value) {
    final v = value.clamp(0, 100).toDouble();
    return Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.text2,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              color: AppColors.line,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v / 100,
                child: Container(
                  color: v >= 80 ? AppColors.limeDeep : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        SizedBox(
          width: 26,
          child: Text(
            v.round().toString(),
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}
