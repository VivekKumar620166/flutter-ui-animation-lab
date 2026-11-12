import 'package:flutter/material.dart';
import '../../../../core/constants/lab_constants.dart';

enum CheckoutMorphState { idle, loading, confirmed }

class MorphingCheckoutButton extends StatelessWidget {
  const MorphingCheckoutButton({
    super.key,
    required this.state,
    required this.onPressed,
  });

  final CheckoutMorphState state;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isLoading = state == CheckoutMorphState.loading;
    final isConfirmed = state == CheckoutMorphState.confirmed;
    final targetWidth = isLoading
        ? LabDimens.buttonCollapsedWidth
        : LabDimens.buttonExpandedWidth;
    final bgColor = isConfirmed ? LabColors.accentEmerald : LabColors.accentCyan;

    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
        height: LabDimens.buttonHeight,
        width: targetWidth,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(isLoading ? 28 : 14),
        ),
        alignment: Alignment.center,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: switch (state) {
            CheckoutMorphState.idle => const Text(
                LabStrings.checkoutIdle,
                key: ValueKey('idle'),
                style: TextStyle(color: LabColors.canvas, fontWeight: FontWeight.w700),
              ),
            CheckoutMorphState.loading => const SizedBox(
                key: ValueKey('loading'),
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: LabColors.canvas,
                ),
              ),
            CheckoutMorphState.confirmed => const Row(
                key: ValueKey('confirmed'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, color: LabColors.canvas, size: 20),
                  SizedBox(width: 8),
                  Text(
                    LabStrings.checkoutConfirmed,
                    style: TextStyle(color: LabColors.canvas, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
          },
        ),
      ),
    );
  }
}
