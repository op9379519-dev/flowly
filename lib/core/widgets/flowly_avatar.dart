import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

class FlowlyAvatar extends StatelessWidget {
  const FlowlyAvatar({
    super.key,
    required this.label,
    this.color = AppColors.primary,
    this.size = 42,
    this.icon,
  });

  final String label;
  final Color color;
  final double size;
  final IconData? icon;

  String get _initials {
    final parts = label.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'F';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDark ? 0.24 : 0.14),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Center(
        child: icon != null
            ? Icon(
                icon,
                size: size * 0.48,
                color: context.isDark
                    ? Color.lerp(color, Colors.white, 0.25)
                    : color,
              )
            : Text(
                _initials,
                style: context.textStyles.titleSmall?.copyWith(
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w800,
                  color: context.isDark
                      ? Color.lerp(color, Colors.white, 0.25)
                      : color,
                ),
              ),
      ),
    );
  }
}

class FlowlyIconBox extends StatelessWidget {
  const FlowlyIconBox({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(
        icon,
        size: size * 0.52,
        color: context.isDark ? Color.lerp(color, Colors.white, 0.22) : color,
      ),
    );
  }
}
