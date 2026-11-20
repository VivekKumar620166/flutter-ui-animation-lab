import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/lab_constants.dart';
import '../../../../shared/widgets/lab_button.dart';
import '../../../../shared/widgets/lab_card.dart';
import '../../domain/repositories/telemetry_repository.dart';
import '../../domain/usecases/step_telemetry_load_usecase.dart';
import '../painters/audio_waveform.dart';
import '../painters/radial_telemetry_gauge.dart';
import '../widgets/morphing_checkout_button.dart';

class AnimationLabPage extends StatefulWidget {
  const AnimationLabPage({
    super.key,
    required this.repository,
    required this.stepLoad,
  });

  final TelemetryRepository repository;
  final StepTelemetryLoadUseCase stepLoad;

  @override
  State<AnimationLabPage> createState() => _AnimationLabPageState();
}

class _AnimationLabPageState extends State<AnimationLabPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  late double _loadFactor;
  CheckoutMorphState _checkoutState = CheckoutMorphState.idle;

  @override
  void initState() {
    super.initState();
    _loadFactor = widget.repository.loadInitial().loadFactor;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  void _boostLoad() {
    setState(() {
      _loadFactor = widget.stepLoad(_loadFactor).loadFactor;
    });
  }

  void _cycleCheckout() {
    setState(() {
      _checkoutState = switch (_checkoutState) {
        CheckoutMorphState.idle => CheckoutMorphState.loading,
        CheckoutMorphState.loading => CheckoutMorphState.confirmed,
        CheckoutMorphState.confirmed => CheckoutMorphState.idle,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(LabStrings.appTitle),
        backgroundColor: LabColors.canvas,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(LabDimens.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              LabStrings.subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LabColors.textMuted),
            ),
            const SizedBox(height: LabDimens.sectionGap),
            LabCard(
              padding: const EdgeInsets.all(LabDimens.cardPadding),
              child: Column(
                children: [
                  Text(
                    LabStrings.gaugeTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  RadialTelemetryGauge(
                    normalizedValue: _loadFactor,
                    label: LabStrings.gaugeMetricLabel,
                  ),
                  const SizedBox(height: 12),
                  LabSecondaryButton(
                    label: LabStrings.boostTelemetry,
                    onPressed: _boostLoad,
                  ),
                ],
              ),
            ),
            const SizedBox(height: LabDimens.sectionGap),
            LabCard(
              padding: const EdgeInsets.all(LabDimens.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LabStrings.waveformTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, _) {
                      return AnimatedWaveformStrip(
                        phase: _waveController.value * 2 * math.pi,
                        amplitudeFactor: _loadFactor,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: LabDimens.sectionGap),
            Center(
              child: MorphingCheckoutButton(
                state: _checkoutState,
                onPressed: _cycleCheckout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
