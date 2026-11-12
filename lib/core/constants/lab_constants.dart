import 'package:flutter/material.dart';

abstract final class LabColors {
  static const Color canvas = Color(0xFF0A0F1A);
  static const Color surface = Color(0xFF131C2E);
  static const Color border = Color(0xFF23324D);
  static const Color accentCyan = Color(0xFF22D3EE);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentEmerald = Color(0xFF10B981);
  static const Color trackMuted = Color(0xFF263550);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
}

abstract final class LabDimens {
  static const double pagePadding = 20;
  static const double sectionGap = 18;
  static const double cardPadding = 18;
  static const double cardRadius = 16;
  static const double gaugeSize = 190;
  static const double waveformHeight = 76;
  static const double buttonHeight = 52;
  static const double buttonExpandedWidth = 260;
  static const double buttonCollapsedWidth = 56;
}

abstract final class LabStrings {
  static const String appTitle = 'Flutter Animation Lab';
  static const String subtitle = 'CustomPainter physics and state-driven transitions';
  static const String gaugeTitle = 'Telemetry Radial Gauge';
  static const String gaugeMetricLabel = 'Engine Load';
  static const String waveformTitle = 'Signal Waveform Painter';
  static const String checkoutIdle = 'Confirm Dispatch';
  static const String checkoutLoading = 'Processing';
  static const String checkoutConfirmed = 'Dispatched';
  static const String boostTelemetry = 'Boost Load (+25%)';
}
