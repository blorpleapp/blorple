import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A turning globe of dots with a few more circling it. When [open] becomes
/// true it unrolls into a sheet of dots that covers the page and flies past.
class ConnectGlobe extends StatefulWidget {
  const ConnectGlobe({
    super.key,
    required this.label,
    required this.open,
    required this.onOpened,
  });

  final String label;
  final bool open;
  final VoidCallback onOpened;

  @override
  State<ConnectGlobe> createState() => _ConnectGlobeState();
}

class _ConnectGlobeState extends State<ConnectGlobe>
    with TickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  final _ticks = <Timer>[];
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) _turn.repeat();
    if (widget.open) _start();
  }

  @override
  void didUpdateWidget(ConnectGlobe old) {
    super.didUpdateWidget(old);
    if (widget.open) _start();
  }

  void _start() {
    if (_started) return;
    _started = true;
    unawaited(HapticFeedback.mediumImpact());
    if (MediaQuery.disableAnimationsOf(context)) {
      scheduleMicrotask(widget.onOpened);
      return;
    }
    // Small ticks while the dots spread, and one firm one as they arrive.
    for (final at in const [130, 250, 360, 460]) {
      _ticks.add(Timer(
        Duration(milliseconds: at),
        HapticFeedback.selectionClick,
      ));
    }
    _ticks.add(Timer(
      const Duration(milliseconds: 700),
      HapticFeedback.heavyImpact,
    ));
    unawaited(_opening.forward().then((_) => widget.onOpened()));
  }

  @override
  void dispose() {
    for (final tick in _ticks) {
      tick.cancel();
    }
    _turn.dispose();
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _GlobePainter(_turn, _opening, colors.onSurface),
          ),
        ),
        Align(
          alignment: const Alignment(0, .42),
          child: FadeTransition(
            opacity: ReverseAnimation(
              CurvedAnimation(parent: _opening, curve: const Interval(0, .25)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlobePainter extends CustomPainter {
  _GlobePainter(this.turn, this.opening, this.color)
      : super(repaint: Listenable.merge([turn, opening]));

  final Animation<double> turn;
  final Animation<double> opening;
  final Color color;

  /// Between dots of the open sheet.
  static const _gap = 25.0;
  static const _radius = 78.0;
  static const _satellites = 16;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final columns = (size.width / _gap).ceil() + 2;
    final rows = (size.height / _gap).ceil() + 2;
    final reach = center.distance;
    final t = opening.value;
    // Flies past the reader at the end.
    final past = Curves.easeInCubic.transform(((t - .55) / .45).clamp(0, 1));
    final zoom = 1 + past * 1.1;
    final fade = 1 - past;
    final spin = turn.value * 2 * math.pi;
    final paint = Paint();

    void dot(Offset at, double radius, double strength) {
      paint.color = color.withValues(alpha: (strength * fade).clamp(0, 1));
      canvas.drawCircle(center + at * zoom, radius * zoom, paint);
    }

    for (var row = 0; row < rows; row++) {
      // Equal steps of height put the same number of dots on every patch.
      final height = 1 - 2 * (row + .5) / rows;
      final ring = math.sqrt(1 - height * height);
      for (var column = 0; column < columns; column++) {
        final around = (column + .5 * (row % 2)) / columns * 2 * math.pi;
        final angle = around - math.pi + spin;
        final x = ring * math.sin(angle);
        final depth = ring * math.cos(angle);
        // Leaning towards the reader a little shows that it is round.
        final y = -height * .94 + depth * .34;
        final front = height * .34 + depth * .94;
        final onGlobe = Offset(x, y) * _radius;
        final onSheet = Offset(
          (column + .5 * (row % 2) - (columns - .5) / 2) * _gap,
          (row - (rows - 1) / 2) * _gap,
        );
        // The middle opens first and the corners last.
        final wait = onSheet.distance / reach * .22;
        final open = Curves.easeInOutCubicEmphasized
            .transform(((t - wait) / .5).clamp(0, 1));
        final near = (front + 1) / 2;
        dot(
          Offset.lerp(onGlobe, onSheet, open)!,
          _mix(.55 + near * 1.05, 1.7, open),
          _mix(.10 + near * near * .8, .55, open),
        );
      }
    }

    for (var i = 0; i < _satellites; i++) {
      final own = i * 2.399963;
      final angle = own + spin * (i.isEven ? 1.6 : -1.2);
      final out = _radius * (1.32 + .5 * ((i * 7) % 10) / 10);
      final away = 1 + Curves.easeIn.transform(math.min(1, t * 1.8)) * 3;
      dot(
        Offset(math.cos(angle), math.sin(angle) * (.55 + .4 * (i % 3) / 2)) *
            (out * away),
        1 + (i % 4) * .5,
        .25 + .45 * (.5 + .5 * math.sin(spin * 2 + own)),
      );
    }
  }

  static double _mix(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(_GlobePainter old) => old.color != color;
}
