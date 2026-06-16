import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';

/// Identity row: initials/photo avatar + username + a star reputation chip.
final class UserAvatarWidget extends StatelessWidget {
  final String? imageUrl;
  final String username;
  final double reputationScore;
  final VoidCallback? onTap;

  const UserAvatarWidget({
    required this.imageUrl,
    required this.username,
    required this.reputationScore,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CgAvatar(username, size: 40, imageUrl: imageUrl),
          const SizedBox(width: 11),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                CgStars(reputationScore, size: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
