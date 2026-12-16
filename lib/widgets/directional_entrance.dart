import 'package:flutter/material.dart';

/// Multi-directional staggered entrance wrapper (Top, Bottom, Left, Right +
/// optional depth scale) driven smoothly by a parent [Animation<double>].
class DirectionalEntrance extends StatelessWidget {
  final Animation<double> animation;
  final double beginInterval;
  final double endInterval;
  final Offset offsetFrom;
  final double scaleFrom;
  final Widget child;

  const DirectionalEntrance({
    super.key,
    required this.animation,
    required this.beginInterval,
    required this.endInterval,
    this.offsetFrom = const Offset(0, 34),
    this.scaleFrom = 1.0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final safeBegin = beginInterval.clamp(0.0, 0.94);
    final safeEnd = endInterval.clamp(safeBegin + 0.05, 1.0);

    // Velvety iOS / Linear-style deceleration curve so motion stays visible,
    // fluid, and unhurried all the way into its resting slot.
    final motionCurve = Interval(
      safeBegin,
      safeEnd,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );

    final fadeEnd = (safeBegin + (safeEnd - safeBegin) * 0.72).clamp(
      safeBegin + 0.04,
      1.0,
    );
    final opacityCurve = Interval(
      safeBegin,
      fadeEnd,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final raw = animation.value.clamp(0.0, 1.0);
        final t = motionCurve.transform(raw);
        final opacity = opacityCurve.transform(raw).clamp(0.0, 1.0);
        final dx = offsetFrom.dx * (1.0 - t);
        final dy = offsetFrom.dy * (1.0 - t);
        final scale = scaleFrom + (1.0 - scaleFrom) * t;

        Widget result = Transform.translate(
          offset: Offset(dx, dy),
          child: child,
        );
        if (scaleFrom != 1.0) {
          result = Transform.scale(scale: scale, child: result);
        }
        return Opacity(opacity: opacity, child: result);
      },
      child: child,
    );
  }
}
