import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import 'flowly_button.dart';

class FlowlyEmptyState extends StatelessWidget {
  const FlowlyEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.accentColor = AppColors.primary,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color accentColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppTokens.s24,
          vertical: compact ? AppTokens.s20 : AppTokens.s40,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 56 : 76,
              height: compact ? 56 : 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withValues(alpha: isDark ? 0.18 : 0.11),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
              child: Icon(
                icon,
                size: compact ? 26 : 34,
                color: isDark
                    ? Color.lerp(accentColor, Colors.white, 0.25)
                    : accentColor,
              ),
            ),
            SizedBox(height: compact ? AppTokens.s12 : AppTokens.s16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: compact
                  ? context.textStyles.titleSmall
                  : context.textStyles.titleLarge,
            ),
            const SizedBox(height: AppTokens.s8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textStyles.bodyMedium,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppTokens.s20),
              FlowlyButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
                height: 46,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
