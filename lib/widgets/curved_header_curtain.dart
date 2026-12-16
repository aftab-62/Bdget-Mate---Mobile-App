import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Paints the signature curved top header & full-screen liquid wave transition
/// curtain in Budget Mate's Royal Indigo Blue (`#3E52DC`).
///
/// [curtainDrop] drives the wave smoothly between:
/// - `0.0`: Resting asymmetrical curved header.
/// - `1.0`: Full-screen Royal Indigo curtain resting cleanly past the bottom edge
///   so the curved cool-slate surface sweeps into view immediately on rise.
class CurvedHeaderCurtain extends StatelessWidget {
  /// `0.0` = resting top header, `1.0` = fully covering the viewport in brand indigo.
  final double curtainDrop;

  /// Optional resting header scale factor (1.0 for Login, ~0.86 for Sign Up).
  final double headerScale;

  const CurvedHeaderCurtain({
    super.key,
    required this.curtainDrop,
    this.headerScale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _CurvedWaveCurtainPainter(
            curtainDrop: curtainDrop.clamp(0.0, 1.0),
            headerScale: headerScale,
          ),
        ),
      ),
    );
  }
}

class _CurvedWaveCurtainPainter extends CustomPainter {
  final double curtainDrop;
  final double headerScale;

  const _CurvedWaveCurtainPainter({
    required this.curtainDrop,
    required this.headerScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = LedgerColors.primaryAction
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (curtainDrop >= 0.999) {
      canvas.drawRect(Rect.fromLTWH(-2, -2, w + 4, h + 4), paint);
      return;
    }

    // Exact fitted quadratic Bezier coordinates:
    // P0 = (0, 0.2375 * H), P1 = (0.55 * W, 0.4000 * H), P2 = (W, 0.0850 * H)
    final baseY0 = h * 0.2375 * headerScale;
    final baseCtrlY = h * 0.4000 * headerScale;
    final baseY2 = h * 0.0850 * headerScale;

    final travel = h * (1.025 - 0.0850 * headerScale);
    final offsetY = curtainDrop * travel;
    final dynamicBelly = math.sin(curtainDrop * math.pi) * (h * 0.125);

    final y0 = baseY0 + offsetY;
    final ctrlX = w * 0.55;
    final ctrlY = baseCtrlY + offsetY + dynamicBelly;
    final y2 = baseY2 + offsetY;

    final path = Path()
      ..moveTo(-2, -2)
      ..lineTo(-2, y0)
      ..quadraticBezierTo(ctrlX, ctrlY, w + 2, y2)
      ..lineTo(w + 2, -2)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CurvedWaveCurtainPainter oldDelegate) {
    return oldDelegate.curtainDrop != curtainDrop ||
        oldDelegate.headerScale != headerScale;
  }
}
