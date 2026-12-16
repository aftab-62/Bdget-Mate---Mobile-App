import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Solid Ledger pine-green (`#116452`) primary button that smoothly morphs into
/// a compact centered pill containing a 3D horizontal two-dot orbiting loader.
class MorphingAuthButton extends StatefulWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;
  final double height;
  final double morphedWidth;

  const MorphingAuthButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
    this.height = 52.0,
    this.morphedWidth = 96.0,
  });

  @override
  State<MorphingAuthButton> createState() => _MorphingAuthButtonState();
}

class _MorphingAuthButtonState extends State<MorphingAuthButton>
    with TickerProviderStateMixin {
  late final AnimationController _morphController;
  late final AnimationController _orbitController;

  late final Animation<double> _widthCurve;
  late final Animation<double> _labelOpacity;
  late final Animation<double> _dotsOpacity;

  bool _isPressed = false;

  @override
  void initState() {
    super.initState();

    _morphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: widget.isLoading ? 1.0 : 0.0,
    );

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 940),
    );

    _widthCurve = CurvedAnimation(
      parent: _morphController,
      curve: Curves.easeInOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );

    _labelOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _morphController,
        curve: const Interval(0.0, 0.32, curve: Curves.easeOut),
      ),
    );

    _dotsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _morphController,
        curve: const Interval(0.55, 1.0, curve: Curves.easeIn),
      ),
    );

    if (widget.isLoading) {
      _orbitController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant MorphingAuthButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading != oldWidget.isLoading) {
      if (widget.isLoading) {
        _morphController.forward();
        _orbitController.repeat();
      } else {
        _morphController.reverse();
        _orbitController.stop();
      }
    }
  }

  @override
  void dispose() {
    _morphController.dispose();
    _orbitController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.isLoading || widget.onPressed == null) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails _) {
    if (_isPressed) setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    if (_isPressed) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: AnimatedScale(
        scale: _isPressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedBuilder(
          animation: _morphController,
          builder: (context, _) {
            final radius = widget.height / 2;
            return CustomSingleChildLayout(
              delegate: _MorphPillLayoutDelegate(
                progress: _widthCurve.value,
                morphedWidth: widget.morphedWidth,
                height: widget.height,
              ),
              child: GestureDetector(
                onTapDown: _handleTapDown,
                onTapUp: _handleTapUp,
                onTapCancel: _handleTapCancel,
                onTap: widget.isLoading || widget.onPressed == null
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        widget.onPressed!();
                      },
                child: Container(
                  height: widget.height,
                  decoration: BoxDecoration(
                    color: _isPressed
                        ? LedgerColors.primaryDark
                        : LedgerColors.primaryAction,
                    borderRadius: BorderRadius.circular(radius),
                    boxShadow: [
                      BoxShadow(
                        color: LedgerColors.primaryAction.withValues(
                          alpha: 0.14,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_labelOpacity.value > 0.01)
                        Opacity(
                          opacity: _labelOpacity.value,
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: const TextStyle(
                              color: LedgerColors.field,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.15,
                            ),
                          ),
                        ),
                      if (_dotsOpacity.value > 0.01)
                        Opacity(
                          opacity: _dotsOpacity.value,
                          child: AnimatedBuilder(
                            animation: _orbitController,
                            builder: (context, _) {
                              return CustomPaint(
                                size: Size(widget.morphedWidth, widget.height),
                                painter: _OrbitingDotsPainter(
                                  progress: _orbitController.value,
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MorphPillLayoutDelegate extends SingleChildLayoutDelegate {
  final double progress;
  final double morphedWidth;
  final double height;

  const _MorphPillLayoutDelegate({
    required this.progress,
    required this.morphedWidth,
    required this.height,
  });

  @override
  Size getSize(BoxConstraints constraints) {
    final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0;
    return Size(w, height);
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final fullWidth = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : 320.0;
    final targetWidth = math.min(morphedWidth, fullWidth);
    final currentWidth = fullWidth - (fullWidth - targetWidth) * progress;
    return BoxConstraints.tightFor(width: currentWidth, height: height);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    return Offset((size.width - childSize.width) / 2, 0);
  }

  @override
  bool shouldRelayout(covariant _MorphPillLayoutDelegate oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.morphedWidth != morphedWidth ||
        oldDelegate.height != height;
  }
}

class _OrbitingDotsPainter extends CustomPainter {
  final double progress;

  const _OrbitingDotsPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final angle = progress * 2 * math.pi;

    const amplitude = 13.5;
    const baseRadius = 4.4;
    const depthScale = 1.1;

    final dots = [
      (
        x: cx + amplitude * math.sin(angle),
        z: math.cos(angle),
      ),
      (
        x: cx + amplitude * math.sin(angle + math.pi),
        z: math.cos(angle + math.pi),
      ),
    ];

    dots.sort((a, b) => a.z.compareTo(b.z));

    for (final dot in dots) {
      final normalizedDepth = (dot.z + 1.0) / 2.0;
      final radius = baseRadius + depthScale * dot.z;
      final opacity = (0.58 + 0.42 * normalizedDepth).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = LedgerColors.field.withValues(alpha: opacity)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      canvas.drawCircle(Offset(dot.x, cy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitingDotsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
