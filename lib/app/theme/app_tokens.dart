import 'package:material_ui/material_ui.dart';

class AppTokens {
  AppTokens._();

  // 8px grid spacing
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;

  // Radii
  static const double radiusSm = 12;
  static const double radiusButton = 16;
  static const double radiusCard = 20;
  static const double radiusSheet = 28;
  static const double radiusPill = 999;

  // Heights
  static const double buttonHeight = 54;
  static const double inputHeight = 54;
  static const double navBarHeight = 72;
  static const double navBottomPadding = 16;
  static const double listBottomClearance = 120;

  // Animations
  static const Duration animFast = Duration(milliseconds: 140);
  static const Duration animNormal = Duration(milliseconds: 240);
  static const Duration animSlow = Duration(milliseconds: 360);

  static List<BoxShadow> cardShadow(bool isDark) {
    if (isDark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];
    }
    return [
      BoxShadow(
        color: const Color(0xFF1A1E46).withValues(alpha: 0.06),
        blurRadius: 22,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: const Color(0xFF1A1E46).withValues(alpha: 0.03),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> primaryGlow(bool isDark) => [
    BoxShadow(
      color: const Color(0xFF6C5CE7).withValues(alpha: isDark ? 0.36 : 0.30),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: s16);
}
