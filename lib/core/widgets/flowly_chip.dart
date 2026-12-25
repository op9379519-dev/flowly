import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

class FlowlyChip extends StatelessWidget {
  const FlowlyChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.color,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final tint = color ?? AppColors.primary;
    final bg = selected
        ? tint.withValues(alpha: isDark ? 0.28 : 0.14)
        : (isDark ? AppColors.darkCardElevated : const Color(0xFFF0F2FA));
    final fg = selected
        ? (isDark ? Color.lerp(tint, Colors.white, 0.35)! : tint)
        : context.textSecondary;
    final border = selected
        ? tint.withValues(alpha: isDark ? 0.55 : 0.35)
        : context.borderColor;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        child: AnimatedContainer(
          duration: AppTokens.animFast,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppTokens.s12 : 14,
            vertical: compact ? 6 : 9,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 13 : 15, color: fg),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style:
                    (compact
                            ? context.textStyles.labelSmall
                            : context.textStyles.labelMedium)
                        ?.copyWith(
                          color: fg,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FlowlyBadge extends StatelessWidget {
  const FlowlyBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 12,
              color: isDark ? Color.lerp(color, Colors.white, 0.25) : color,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: context.textStyles.labelSmall?.copyWith(
              color: isDark ? Color.lerp(color, Colors.white, 0.25) : color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
