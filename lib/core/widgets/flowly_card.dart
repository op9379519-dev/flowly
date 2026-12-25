import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

class FlowlyCard extends StatelessWidget {
  const FlowlyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.s16),
    this.margin,
    this.onTap,
    this.onLongPress,
    this.color,
    this.gradient,
    this.borderColor,
    this.radius = AppTokens.radiusCard,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderRadius = BorderRadius.circular(radius);
    final effectiveColor =
        color ?? (elevated ? context.cardElevatedColor : context.cardColor);
    final effectiveBorder = gradient != null
        ? null
        : Border.all(
            color: borderColor ?? context.borderColor,
            width: isDark ? 1 : 0.75,
          );

    final content = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? effectiveColor : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: effectiveBorder,
        boxShadow: gradient != null
            ? AppTokens.primaryGlow(isDark)
            : AppTokens.cardShadow(isDark),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: borderRadius,
          splashColor: AppColors.primary.withValues(alpha: 0.08),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (onTap == null && onLongPress == null) {
      return Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: gradient == null ? effectiveColor : null,
          gradient: gradient,
          borderRadius: borderRadius,
          border: effectiveBorder,
          boxShadow: gradient != null
              ? AppTokens.primaryGlow(isDark)
              : AppTokens.cardShadow(isDark),
        ),
        child: child,
      );
    }

    return content;
  }
}
