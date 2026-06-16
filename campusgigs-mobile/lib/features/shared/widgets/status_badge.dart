import 'package:flutter/material.dart';

import '../../../core/widgets/status_pill.dart';

/// Thin compatibility shim — the whole app's status chips now render as the
/// design-system [StatusPill] (7px colored dot + label on a `chip` pill). Kept
/// so existing call sites (`StatusBadge(status: ...)`) don't need touching.
final class StatusBadge extends StatelessWidget {
  final dynamic status;

  const StatusBadge({
    required this.status,
    super.key,
  });

  @override
  Widget build(BuildContext context) => StatusPill(status);
}
