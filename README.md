# Flutter UI Animation Lab

Standalone Flutter rendering lab showcasing `CustomPainter` gauges, waveform synthesis, and morphing CTA state transitions using centralized theme/constants.

## Components
- `RadialTelemetryGauge`: Smooth `TweenAnimationBuilder` arc + threshold-colored needle gauge.
- `AnimatedWaveformStrip`: Phase-driven canvas bar visualizer.
- `MorphingCheckoutButton`: Animated pill collapse + spinner/confirmation state switcher.

## Verification
```bash
flutter analyze --no-fatal-infos
flutter test
```
