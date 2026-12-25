import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

enum FlowlyButtonVariant { primary, secondary, danger, ghost }

class FlowlyButton extends StatefulWidget {
  const FlowlyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = FlowlyButtonVariant.primary,
    this.isLoading = false,
    this.expand = true,
    this.height = AppTokens.buttonHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final FlowlyButtonVariant variant;
  final bool isLoading;
  final bool expand;
  final double height;

  @override
  State<FlowlyButton> createState() => _FlowlyButtonState();
}

class _FlowlyButtonState extends State<FlowlyButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final radius = BorderRadius.circular(AppTokens.radiusButton);

    Gradient? gradient;
    Color? bgColor;
    Color fgColor;
    Border? border;
    List<BoxShadow>? shadows;

    switch (widget.variant) {
      case FlowlyButtonVariant.primary:
        if (_enabled) {
          gradient = AppColors.primaryButtonGradient;
          shadows = AppTokens.primaryGlow(isDark);
          fgColor = Colors.white;
        } else {
          bgColor = isDark
              ? AppColors.darkBorder.withValues(alpha: 0.8)
              : const Color(0xFFDDE1EE);
          fgColor = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
        }
      case FlowlyButtonVariant.secondary:
        bgColor = _enabled
            ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1)
            : (isDark ? AppColors.darkCardElevated : const Color(0xFFECEFF6));
        fgColor = _enabled
            ? (isDark ? const Color(0xFFD6D0FF) : AppColors.primaryDark)
            : context.textMuted;
        border = Border.all(
          color: _enabled
              ? AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.18)
              : context.borderColor,
        );
      case FlowlyButtonVariant.danger:
        bgColor = _enabled
            ? AppColors.danger.withValues(alpha: isDark ? 0.2 : 0.11)
            : context.cardElevatedColor;
        fgColor = _enabled ? AppColors.danger : context.textMuted;
        border = Border.all(
          color: _enabled
              ? AppColors.danger.withValues(alpha: 0.3)
              : context.borderColor,
        );
      case FlowlyButtonVariant.ghost:
        bgColor = Colors.transparent;
        fgColor = _enabled ? context.textPrimary : context.textMuted;
    }

    final child = AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: AppTokens.animFast,
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: AppTokens.animFast,
        height: widget.height,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s20),
        decoration: BoxDecoration(
          gradient: gradient,
          color: gradient == null ? bgColor : null,
          borderRadius: radius,
          border: border,
          boxShadow: _pressed ? null : shadows,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _enabled ? _handleTap : null,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            borderRadius: radius,
            splashColor: fgColor.withValues(alpha: 0.12),
            highlightColor: Colors.transparent,
            child: Center(
              widthFactor: widget.expand ? null : 1,
              child: widget.isLoading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: 20, color: fgColor),
                          const SizedBox(width: AppTokens.s8),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.labelLarge?.copyWith(
                              color: fgColor,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: widget.expand
          ? SizedBox(width: double.infinity, child: child)
          : child,
    );
  }
}
