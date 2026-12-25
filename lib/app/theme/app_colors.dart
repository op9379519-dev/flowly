import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Brand
  static const primary = Color(0xFF6C5CE7);
  static const primaryLight = Color(0xFF8F7EFF);
  static const primaryDark = Color(0xFF5141D4);
  static const accent = Color(0xFF00D1B2);
  static const accentSoft = Color(0xFF14E4C6);

  // Dark surfaces
  static const darkBg = Color(0xFF0F1020);
  static const darkSurface = Color(0xFF17192E);
  static const darkCard = Color(0xFF1D2038);
  static const darkCardElevated = Color(0xFF232746);
  static const darkBorder = Color(0xFF2A2E4F);
  static const darkTextPrimary = Color(0xFFF3F4FA);
  static const darkTextSecondary = Color(0xFFA0A6C3);
  static const darkTextMuted = Color(0xFF6E7494);

  // Light surfaces
  static const lightBg = Color(0xFFF6F7FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightCardElevated = Color(0xFFF9FAFE);
  static const lightBorder = Color(0xFFE7EAF4);
  static const lightTextPrimary = Color(0xFF15182E);
  static const lightTextSecondary = Color(0xFF5D6380);
  static const lightTextMuted = Color(0xFF8E95B2);

  // Semantic
  static const success = Color(0xFF00C48C);
  static const warning = Color(0xFFFFB020);
  static const danger = Color(0xFFFF5C77);
  static const info = Color(0xFF4DA6FF);

  // Gradients
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8575FF), primary, Color(0xFF5141D4)],
  );

  static const primaryButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7D6DF5), primary],
  );

  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentSoft, accent],
  );

  static Color fromHex(String? hex, {Color fallback = primary}) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final value = int.tryParse('FF$clean', radix: 16);
      if (value != null) return Color(value);
    } else if (clean.length == 8) {
      final value = int.tryParse(clean, radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

extension FlowlyThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;

  Color get bgColor => isDark ? AppColors.darkBg : AppColors.lightBg;
  Color get cardColor => isDark ? AppColors.darkCard : AppColors.lightCard;
  Color get cardElevatedColor =>
      isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
  Color get borderColor =>
      isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Color get textPrimary =>
      isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
  Color get textSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
  Color get textMuted =>
      isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
}
