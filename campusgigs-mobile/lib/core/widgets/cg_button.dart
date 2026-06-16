import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_theme.dart';

enum CgButtonVariant { lime, ink, ghost }

/// Pill button (style guide §5). `lime` = lime fill / ink text (default "go"
/// action), `ink` = ink fill / white text (trailing icon may be lime), `ghost`
/// = transparent with 1.5px line border. Height 54 (default) or 42 (`small`).
final class CgButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final CgButtonVariant variant;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final bool small;
  final bool expand;
  final bool loading;

  const CgButton({
    required this.label,
    required this.onPressed,
    this.variant = CgButtonVariant.lime,
    this.trailingIcon,
    this.leadingIcon,
    this.small = false,
    this.expand = true,
    this.loading = false,
    super.key,
  });

  const CgButton.lime({
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.leadingIcon,
    this.small = false,
    this.expand = true,
    this.loading = false,
    super.key,
  }) : variant = CgButtonVariant.lime;

  const CgButton.ink({
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.leadingIcon,
    this.small = false,
    this.expand = true,
    this.loading = false,
    super.key,
  }) : variant = CgButtonVariant.ink;

  const CgButton.ghost({
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.leadingIcon,
    this.small = false,
    this.expand = true,
    this.loading = false,
    super.key,
  }) : variant = CgButtonVariant.ghost;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      CgButtonVariant.lime => (AppColors.lime, AppColors.onLime, BorderSide.none),
      CgButtonVariant.ink => (AppColors.ink, Colors.white, BorderSide.none),
      CgButtonVariant.ghost => (
          Colors.transparent,
          AppColors.text,
          const BorderSide(color: AppColors.line, width: 1.5),
        ),
    };
    final height = small ? 42.0 : 54.0;

    final content = loading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 19, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: fg,
                    fontSize: small ? 13.5 : 15.5,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, size: 19, color: fg),
              ],
            ],
          );

    final br = BorderRadius.circular(AppRadius.pill);
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: br, side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: loading ? null : onPressed,
        child: SizedBox(
          height: height,
          width: expand ? double.infinity : null,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 16 : 22),
            child: Center(child: content),
          ),
        ),
      ),
    );
  }
}
