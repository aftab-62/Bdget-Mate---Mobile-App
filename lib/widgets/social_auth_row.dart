import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Row of 3 pure-white circular social auth buttons (Facebook, Google, Apple)
/// matching the video's exact crisp vector badges and staggered left-to-right
/// pop-in reveal animation.
class SocialAuthRow extends StatelessWidget {
  final Animation<double> facebookAnimation;
  final Animation<double> googleAnimation;
  final Animation<double> appleAnimation;
  final ValueChanged<String>? onProviderTap;
  final bool enabled;

  const SocialAuthRow({
    super.key,
    required this.facebookAnimation,
    required this.googleAnimation,
    required this.appleAnimation,
    this.onProviderTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _AnimatedSocialButton(
          animation: facebookAnimation,
          semanticLabel: 'Continue with Facebook',
          enabled: enabled,
          onTap: () => onProviderTap?.call('Facebook'),
          icon: CustomPaint(
            size: const Size(24, 24),
            painter: _FacebookLogoPainter(),
          ),
        ),
        const SizedBox(width: 22),
        _AnimatedSocialButton(
          animation: googleAnimation,
          semanticLabel: 'Continue with Google',
          enabled: enabled,
          onTap: () => onProviderTap?.call('Google'),
          icon: CustomPaint(
            size: const Size(22, 22),
            painter: _GoogleLogoPainter(),
          ),
        ),
        const SizedBox(width: 22),
        _AnimatedSocialButton(
          animation: appleAnimation,
          semanticLabel: 'Continue with Apple',
          enabled: enabled,
          onTap: () => onProviderTap?.call('Apple'),
          icon: CustomPaint(
            size: const Size(22, 22),
            painter: _AppleLogoPainter(),
          ),
        ),
      ],
    );
  }
}

class _AnimatedSocialButton extends StatefulWidget {
  final Animation<double> animation;
  final Widget icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool enabled;

  const _AnimatedSocialButton({
    required this.animation,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    required this.enabled,
  });

  @override
  State<_AnimatedSocialButton> createState() => _AnimatedSocialButtonState();
}

class _AnimatedSocialButtonState extends State<_AnimatedSocialButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        final t = widget.animation.value.clamp(0.0, 1.0);
        final scale = 0.65 + 0.35 * t;
        final dy = (1.0 - t) * 10.0;

        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: Semantics(
        button: true,
        label: widget.semanticLabel,
        child: AnimatedScale(
          scale: _pressed ? 0.91 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: GestureDetector(
            onTapDown: (_) {
              if (widget.enabled) setState(() => _pressed = true);
            },
            onTapUp: (_) {
              if (_pressed) setState(() => _pressed = false);
            },
            onTapCancel: () {
              if (_pressed) setState(() => _pressed = false);
            },
            onTap: widget.enabled
                ? () {
                    HapticFeedback.selectionClick();
                    widget.onTap();
                  }
                : null,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: LedgerColors.field,
                shape: BoxShape.circle,
                border: Border.all(color: LedgerColors.divider),
                boxShadow: [
                  BoxShadow(
                    color: LedgerColors.text.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: widget.icon,
            ),
          ),
        ),
      ),
    );
  }
}

/// Official blue Facebook emblem (#1877F2 circle + crisp white 'f').
class _FacebookLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, size.height / 2);

    // Clip to circle so the 'f' stem finishes cleanly at the bottom arc
    final circlePath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: r));
    canvas.save();
    canvas.clipPath(circlePath);

    final bgPaint = Paint()
      ..color = const Color(0xFF1877F2)
      ..isAntiAlias = true;
    canvas.drawCircle(center, r, bgPaint);

    // Draw crisp Facebook 'f' silhouette
    final w = size.width;
    final h = size.height;
    final fPath = Path()
      ..moveTo(w * 0.675, h * 0.625)
      ..lineTo(w * 0.715, h * 0.485)
      ..lineTo(w * 0.575, h * 0.485)
      ..lineTo(w * 0.575, h * 0.395)
      ..quadraticBezierTo(w * 0.575, h * 0.335, w * 0.640, h * 0.335)
      ..lineTo(w * 0.720, h * 0.335)
      ..lineTo(w * 0.720, h * 0.215)
      ..quadraticBezierTo(w * 0.655, h * 0.205, w * 0.600, h * 0.205)
      ..quadraticBezierTo(w * 0.440, h * 0.205, w * 0.440, h * 0.365)
      ..lineTo(w * 0.440, h * 0.485)
      ..lineTo(w * 0.330, h * 0.485)
      ..lineTo(w * 0.330, h * 0.625)
      ..lineTo(w * 0.440, h * 0.625)
      ..lineTo(w * 0.440, h * 1.02)
      ..lineTo(w * 0.575, h * 1.02)
      ..lineTo(w * 0.575, h * 0.625)
      ..close();

    final fPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(fPath, fPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Official 4-color Google 'G' mark (#EA4335, #FBBC05, #34A853, #4285F4).
class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final cx = size.width / 2;
    final cy = size.height / 2;
    final stroke = s * 0.205;
    final radius = (s - stroke) / 2;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    double deg(double d) => d * math.pi / 180.0;

    // Clip all Google strokes cleanly to outer circle so the right crossbar
    // merges seamlessly with the outer blue arc with zero square overhang.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: s / 2)),
    );

    // Red top arc (-142° to -44°)
    canvas.drawArc(rect, deg(-142), deg(100), false, arcPaint(const Color(0xFFEA4335)));
    // Yellow left arc (142° to 220°)
    canvas.drawArc(rect, deg(142), deg(78), false, arcPaint(const Color(0xFFFBBC05)));
    // Green bottom arc (38° to 144°)
    canvas.drawArc(rect, deg(38), deg(106), false, arcPaint(const Color(0xFF34A853)));
    // Blue right arc (-8° to +42°)
    canvas.drawArc(rect, deg(-8), deg(50), false, arcPaint(const Color(0xFF4285F4)));

    // Blue horizontal crossbar of 'G'
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawRect(
      Rect.fromLTWH(
        cx,
        cy - stroke * 0.47,
        s / 2,
        stroke * 0.94,
      ),
      barPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Crisp black Apple silhouette logo with tilted leaf & side bite cutout.
class _AppleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = LedgerColors.text
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Tilted leaf on top
    final leaf = Path()
      ..moveTo(w * 0.51, h * 0.24)
      ..cubicTo(w * 0.50, h * 0.11, w * 0.61, h * 0.03, w * 0.71, h * 0.03)
      ..cubicTo(w * 0.72, h * 0.16, w * 0.61, h * 0.25, w * 0.51, h * 0.24)
      ..close();

    // Twin-lobed apple body
    final body = Path()
      ..moveTo(w * 0.51, h * 0.30)
      ..cubicTo(w * 0.42, h * 0.26, w * 0.28, h * 0.25, w * 0.20, h * 0.34)
      ..cubicTo(w * 0.09, h * 0.46, w * 0.13, h * 0.72, w * 0.26, h * 0.89)
      ..cubicTo(w * 0.32, h * 0.96, w * 0.39, h * 0.98, w * 0.45, h * 0.95)
      ..cubicTo(w * 0.49, h * 0.93, w * 0.53, h * 0.93, w * 0.58, h * 0.95)
      ..cubicTo(w * 0.64, h * 0.98, w * 0.71, h * 0.95, w * 0.77, h * 0.88)
      ..cubicTo(w * 0.85, h * 0.78, w * 0.89, h * 0.65, w * 0.89, h * 0.53)
      ..cubicTo(w * 0.89, h * 0.37, w * 0.78, h * 0.25, w * 0.64, h * 0.26)
      ..cubicTo(w * 0.58, h * 0.27, w * 0.54, h * 0.29, w * 0.51, h * 0.30)
      ..close();

    // Clean circular bite on the right side
    final bite = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(w * 0.91, h * 0.52),
          radius: w * 0.17,
        ),
      );

    final bittenBody = Path.combine(PathOperation.difference, body, bite);
    canvas.drawPath(bittenBody, paint);
    canvas.drawPath(leaf, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
