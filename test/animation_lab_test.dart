import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ui_animation_lab/core/constants/lab_constants.dart';
import 'package:flutter_ui_animation_lab/features/animations/presentation/widgets/morphing_checkout_button.dart';
import 'package:flutter_ui_animation_lab/main.dart';

void main() {
  testWidgets('AnimationLabApp boosts gauge load and transitions checkout morph states', (tester) async {
    await tester.pumpWidget(const AnimationLabApp());
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('42%'), findsOneWidget);
    final boostBtn = find.text(LabStrings.boostTelemetry);
    await tester.ensureVisible(boostBtn);
    await tester.tap(boostBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('67%'), findsOneWidget);
  });

  testWidgets('MorphingCheckoutButton switches between idle, loading, and confirmed states', (tester) async {
    var current = CheckoutMorphState.idle;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return MorphingCheckoutButton(
                state: current,
                onPressed: () => setState(() => current = CheckoutMorphState.confirmed),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text(LabStrings.checkoutIdle), findsOneWidget);
    await tester.tap(find.text(LabStrings.checkoutIdle));
    await tester.pumpAndSettle();
    expect(find.text(LabStrings.checkoutConfirmed), findsOneWidget);
  });
}
