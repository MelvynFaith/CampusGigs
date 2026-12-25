import 'package:flutter/material.dart';

import '../../../core/error/failures.dart';
import '../../../core/theme/app_colors.dart';

final class ApiErrorWidget extends StatelessWidget {
  final Failure failure;
  final VoidCallback onRetry;

  const ApiErrorWidget({
    required this.failure,
    required this.onRetry,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.18)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              'Something did not load',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              _friendlyMessage(failure),
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              failure.message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  String _friendlyMessage(Failure failure) {
    return switch (failure) {
      NetworkFailure() => 'Check your connection and try again.',
      UnauthorizedFailure() => 'Please sign in again to continue.',
      NotFoundFailure() => 'We could not find that item anymore.',
      ValidationFailure() => 'Please review the details and try again.',
      CacheFailure() => 'Saved data is unavailable right now.',
      _ => 'Please try again in a moment.',
    };
  }
}
