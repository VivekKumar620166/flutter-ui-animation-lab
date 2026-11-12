import 'package:flutter/material.dart';
import '../constants/lab_constants.dart';

abstract final class LabTheme {
  static ThemeData dark() {
    final scheme = ColorScheme.dark(
      surface: LabColors.surface,
      primary: LabColors.accentCyan,
      secondary: LabColors.accentEmerald,
      onSurface: LabColors.textPrimary,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: LabColors.canvas,
      cardTheme: CardThemeData(
        color: LabColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LabDimens.cardRadius),
          side: const BorderSide(color: LabColors.border),
        ),
      ),
    );
  }
}
