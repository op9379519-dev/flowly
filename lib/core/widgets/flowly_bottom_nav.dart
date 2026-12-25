import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

class FlowlyNavItem {
  const FlowlyNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class FlowlyBottomNav extends StatelessWidget {
  const FlowlyBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.onQuickAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onQuickAdd;

  static const _items = [
    FlowlyNavItem(
      label: 'Today',
      icon: Icons.wb_sunny_outlined,
      activeIcon: Icons.wb_sunny_rounded,
    ),
    FlowlyNavItem(
      label: 'Tasks',
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
    ),
    FlowlyNavItem(
      label: 'Money',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
    FlowlyNavItem(
      label: 'Work',
      icon: Icons.work_outline_rounded,
      activeIcon: Icons.work_rounded,
    ),
    FlowlyNavItem(
      label: 'More',
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final barBg = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.96);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.s12,
        0,
        AppTokens.s12,
        bottomInset > 0 ? bottomInset + 6 : AppTokens.navBottomPadding,
      ),
      child: SizedBox(
        height: 76,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: 66,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: barBg,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.lightBorder,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.45)
                            : const Color(0xFF1A1E46).withValues(alpha: 0.12),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            _NavTabButton(
                              item: _items[0],
                              selected: currentIndex == 0,
                              onTap: () => _tapTab(0),
                            ),
                            _NavTabButton(
                              item: _items[1],
                              selected: currentIndex == 1,
                              onTap: () => _tapTab(1),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 60),
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            _NavTabButton(
                              item: _items[2],
                              selected: currentIndex == 2,
                              onTap: () => _tapTab(2),
                            ),
                            _NavTabButton(
                              item: _items[3],
                              selected: currentIndex == 3,
                              onTap: () => _tapTab(3),
                            ),
                            _NavTabButton(
                              item: _items[4],
                              selected: currentIndex == 4,
                              onTap: () => _tapTab(4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Align the elevated "+" button identically to the 60px gap slot at any width.
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(flex: 2, child: SizedBox.shrink()),
                    SizedBox(
                      width: 60,
                      child: Center(
                        child: _QuickAddCenterButton(onTap: onQuickAdd),
                      ),
                    ),
                    const Expanded(flex: 3, child: SizedBox.shrink()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _tapTab(int index) {
    HapticFeedback.selectionClick();
    onSelect(index);
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FlowlyNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final activeColor = isDark ? AppColors.primaryLight : AppColors.primary;
    final color = selected ? activeColor : context.textMuted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: AppColors.primary.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppTokens.animFast,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 21,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: context.textStyles.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAddCenterButton extends StatefulWidget {
  const _QuickAddCenterButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_QuickAddCenterButton> createState() => _QuickAddCenterButtonState();
}

class _QuickAddCenterButtonState extends State<_QuickAddCenterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Quick Add',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.mediumImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: AppTokens.animFast,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              border: Border.all(
                color: context.isDark ? AppColors.darkBg : AppColors.lightBg,
                width: 3.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.45),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}
