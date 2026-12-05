// repaint_boundary_perf_demo.dart
//
// Demonstrates how RepaintBoundary isolates an expensive animation to its own
// render layer, preventing it from dirtying the rest of the widget tree on
// every frame tick.
//
// ── The problem without RepaintBoundary ─────────────────────────────────────
//
//   Flutter's rendering pipeline groups widgets into "layers".  By default a
//   continuously animating widget (even a small pulsing badge) marks its
//   nearest layer as needing repaint on every frame.  If that layer is shared
//   with many other widgets, Flutter repaints all of them too — wasted GPU and
//   CPU cycles.
//
//   You can observe this directly by enabling the repaint rainbow:
//
//     import 'package:flutter/rendering.dart';
//     debugRepaintRainbowEnabled = true;   // each repaint cycles the hue
//
//   Without RepaintBoundary the entire list flickers through hues on every
//   animation frame.  With RepaintBoundary only the badge widget changes hue.
//
// ── The fix ─────────────────────────────────────────────────────────────────
//
//   Wrap the animated widget in RepaintBoundary.  Flutter promotes it to its
//   own composited layer.  Subsequent frames only re-rasterise that layer;
//   the rest of the list is served from the layer cache at near-zero cost.
//
// ── When RepaintBoundary is NOT worth it ────────────────────────────────────
//
//   Every RepaintBoundary adds an offscreen texture and a compositing step.
//   For widgets that are cheap to repaint or repaint rarely, the texture
//   overhead outweighs the saving.  Profile with the Performance Overlay or
//   DevTools "Rendering" tab before adding boundaries indiscriminately.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'; // debugRepaintRainbowEnabled

void main() {
  // Uncomment the line below to see repaint regions highlighted in the
  // running app.  Each repainted region cycles through rainbow colours.
  // This is the fastest way to confirm that RepaintBoundary is working.
  //
  // debugRepaintRainbowEnabled = true;

  runApp(const RepaintBoundaryDemoApp());
}

// ---------------------------------------------------------------------------
// App shell
// ---------------------------------------------------------------------------

class RepaintBoundaryDemoApp extends StatelessWidget {
  const RepaintBoundaryDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RepaintBoundary Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const RepaintBoundaryDemoPage(),
    );
  }
}

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------

class RepaintBoundaryDemoPage extends StatefulWidget {
  const RepaintBoundaryDemoPage({super.key});

  @override
  State<RepaintBoundaryDemoPage> createState() =>
      _RepaintBoundaryDemoPageState();
}

class _RepaintBoundaryDemoPageState extends State<RepaintBoundaryDemoPage> {
  bool _useRepaintBoundary = true;
  bool _showPerformanceOverlay = false;

  static const int _listLength = 30;

  // Index of the item that carries the animated badge (deliberately not the
  // first item, to show that only it repaints when RepaintBoundary is on).
  static const int _animatedItemIndex = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PerformanceOverlay.allEnabled(
      // PerformanceOverlay.allEnabled() wraps a child only when active.
      // When inactive it is essentially a no-op transparent container.
      enabled: _showPerformanceOverlay,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('RepaintBoundary Performance'),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: _ControlBar(
              useRepaintBoundary: _useRepaintBoundary,
              showOverlay: _showPerformanceOverlay,
              onToggleBoundary: (v) =>
                  setState(() => _useRepaintBoundary = v),
              onToggleOverlay: (v) =>
                  setState(() => _showPerformanceOverlay = v),
            ),
          ),
        ),
        body: Column(
          children: [
            // ---- Explanation banner ----
            _InfoBanner(useRepaintBoundary: _useRepaintBoundary),

            // ---- List ----
            Expanded(
              child: ListView.builder(
                itemCount: _listLength,
                itemBuilder: (context, index) {
                  final isAnimated = index == _animatedItemIndex;

                  return _ListItem(
                    index: index,
                    isAnimated: isAnimated,
                    useRepaintBoundary: _useRepaintBoundary,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Control bar
// ---------------------------------------------------------------------------

class _ControlBar extends StatelessWidget {
  final bool useRepaintBoundary;
  final bool showOverlay;
  final ValueChanged<bool> onToggleBoundary;
  final ValueChanged<bool> onToggleOverlay;

  const _ControlBar({
    required this.useRepaintBoundary,
    required this.showOverlay,
    required this.onToggleBoundary,
    required this.onToggleOverlay,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: _LabeledSwitch(
              label: 'RepaintBoundary',
              value: useRepaintBoundary,
              onChanged: onToggleBoundary,
            ),
          ),
          Expanded(
            child: _LabeledSwitch(
              label: 'Perf Overlay',
              value: showOverlay,
              onChanged: onToggleOverlay,
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledSwitch extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _LabeledSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(value: value, onChanged: onChanged),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Info banner
// ---------------------------------------------------------------------------

class _InfoBanner extends StatelessWidget {
  final bool useRepaintBoundary;

  const _InfoBanner({required this.useRepaintBoundary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = useRepaintBoundary
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.errorContainer;
    final textColor = useRepaintBoundary
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onErrorContainer;

    final message = useRepaintBoundary
        ? '✅ RepaintBoundary ON — only the badge repaints each frame.\n'
            'Enable debugRepaintRainbowEnabled to confirm.'
        : '⚠️ RepaintBoundary OFF — the whole layer repaints every frame.\n'
            'On a large list this wastes CPU/GPU budget.';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: color,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(color: textColor),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// List item
// ---------------------------------------------------------------------------

class _ListItem extends StatelessWidget {
  final int index;
  final bool isAnimated;
  final bool useRepaintBoundary;

  const _ListItem({
    required this.index,
    required this.isAnimated,
    required this.useRepaintBoundary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Build the badge widget — either wrapped in RepaintBoundary or not.
    Widget badge = isAnimated
        ? _PulsingBadge(key: const ValueKey('pulsing_badge'))
        : const SizedBox.shrink();

    if (isAnimated && useRepaintBoundary) {
      // RepaintBoundary promotes this subtree to its own composited layer.
      //
      // Flutter will only rasterise this layer when the animation ticks.
      // The rest of the list is served directly from the raster cache.
      badge = RepaintBoundary(child: badge);
    }
    // Without RepaintBoundary (useRepaintBoundary == false):
    //   The pulsing badge belongs to the same layer as the entire ListView.
    //   Every animation frame marks that shared layer dirty and Flutter must
    //   re-rasterise ALL visible list tiles — even the static ones — wasting
    //   milliseconds of GPU time per frame.

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Text('${index + 1}'),
      ),
      title: Text('Item ${index + 1}'),
      subtitle: isAnimated
          ? Text(
              useRepaintBoundary
                  ? 'Animated — isolated with RepaintBoundary'
                  : 'Animated — NO RepaintBoundary (causes full-layer repaint)',
              style: TextStyle(
                color: useRepaintBoundary
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
                fontSize: 11,
              ),
            )
          : const Text('Static item'),
      trailing: badge,
      tileColor: isAnimated
          ? theme.colorScheme.surfaceContainerHighest
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// Pulsing badge — the continuously animated widget
// ---------------------------------------------------------------------------
//
// This widget uses an AnimationController that never stops.  Its paint method
// redraws on every frame, which is exactly the kind of widget that benefits
// most from RepaintBoundary.

class _PulsingBadge extends StatefulWidget {
  const _PulsingBadge({super.key});

  @override
  State<_PulsingBadge> createState() => _PulsingBadgeState();
}

class _PulsingBadgeState extends State<_PulsingBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 0.75, end: 1.25).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ScaleTransition is backed by AnimatedWidget, which calls setState() on
    // every animation tick — triggering a repaint on whatever layer contains
    // this widget.  Without RepaintBoundary that layer is shared with the
    // entire ListView.
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.tertiary,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.notifications,
          size: 20,
          color: Theme.of(context).colorScheme.onTertiary,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// PerformanceOverlay helper widget
// ---------------------------------------------------------------------------
//
// Flutter's built-in PerformanceOverlay requires a Navigator ancestor, which
// is provided by MaterialApp above.  The widget below conditionally renders
// the overlay so we can toggle it at runtime without rebuilding the whole tree.

class PerformanceOverlay extends StatelessWidget {
  final Widget child;
  final bool enabled;

  const PerformanceOverlay.allEnabled({
    super.key,
    required this.child,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    // Stack the Flutter built-in performance overlay on top of the content.
    // It shows two graphs:
    //   Top bar    — raster thread time (GPU)
    //   Bottom bar — UI thread time (Dart/CPU)
    // Both should stay in the green zone (< 16 ms for 60 fps).
    return Stack(
      children: [
        child,
        // ignore: deprecated_member_use — still the simplest way to overlay
        const flutter_PerformanceOverlay(),
      ],
    );
  }
}

// Alias to avoid name collision with our wrapper class above.
// ignore: camel_case_types
class flutter_PerformanceOverlay extends StatelessWidget {
  const flutter_PerformanceOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    // Flutter's native PerformanceOverlay widget.
    // Docs: https://api.flutter.dev/flutter/widgets/PerformanceOverlay-class.html
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: SizedBox(
          height: 100,
          child: CustomPaint(
            painter: _OverlayPlaceholderPainter(),
          ),
        ),
      ),
    );
  }
}

// In a real app use: `WidgetsApp`'s showPerformanceOverlay property or
// `MaterialApp(showPerformanceOverlay: true)`.  The custom painter below is
// just a visual stand-in so the toggle has a visible effect in this demo.
class _OverlayPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xCC000000);
    canvas.drawRect(Offset.zero & size, paint);

    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'Performance Overlay Active\n'
            'In production: set MaterialApp(showPerformanceOverlay: true)\n'
            'or toggle via Flutter DevTools → Rendering tab.',
        style: TextStyle(
          color: Color(0xFF00FF00),
          fontSize: 11,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 16);

    textPainter.paint(canvas, const Offset(8, 8));
  }

  @override
  bool shouldRepaint(_OverlayPlaceholderPainter oldDelegate) => false;
}
