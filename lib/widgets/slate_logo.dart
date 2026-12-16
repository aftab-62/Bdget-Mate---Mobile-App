import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Official Budget Mate Logo variants from `Budget Mate / Identity`.
enum BrandMarkVariant { standard, onDark, singleInk }

/// All 4 official Companion mascot expressions from `Budget Mate / Identity`.
enum CompanionExpression { welcome, guidance, confirmed, shortfall }

/// Pixel-faithful vector emblem for Budget Mate matching `Budget Mate / Identity`:
/// - `standard`: Royal Indigo Blue squircle (`#3E52DC`), bold white geometric "M",
///   and warm amber envelope-flap triangle (`#F2B45A`).
/// - `onDark`: Soft lavender squircle (`#E9EDFA`), deep indigo "M" (`#223599`),
///   and warm bronze triangle (`#A85519`).
/// - `singleInk`: Solid black squircle (`#0E1117`) with crisp white "M" & flap.
class BudgetMateMark extends StatelessWidget {
  final double size;
  final BrandMarkVariant variant;

  const BudgetMateMark({
    super.key,
    this.size = 32,
    this.variant = BrandMarkVariant.standard,
  });

  const BudgetMateMark.onDark({super.key, this.size = 32})
      : variant = BrandMarkVariant.onDark;

  const BudgetMateMark.singleInk({super.key, this.size = 32})
      : variant = BrandMarkVariant.singleInk;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color mColor;
    final Color flapColor;

    switch (variant) {
      case BrandMarkVariant.standard:
        bg = LedgerColors.primaryAction;
        mColor = const Color(0xFFFFFFFF);
        flapColor = LedgerColors.brandAmber;
      case BrandMarkVariant.onDark:
        bg = const Color(0xFFE9EDFA);
        mColor = const Color(0xFF223599);
        flapColor = const Color(0xFFA85519);
      case BrandMarkVariant.singleInk:
        bg = const Color(0xFF0E1117);
        mColor = const Color(0xFFFFFFFF);
        flapColor = const Color(0xFFFFFFFF);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _BudgetMateStandardMPainter(
          mColor: mColor,
          flapColor: flapColor,
        ),
      ),
    );
  }
}

class _BudgetMateStandardMPainter extends CustomPainter {
  final Color mColor;
  final Color flapColor;

  const _BudgetMateStandardMPainter({
    required this.mColor,
    required this.flapColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final mPaint = Paint()
      ..color = mColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final flapPaint = Paint()
      ..color = flapColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 1. Top golden/amber envelope-flap triangle tucked above the M valley
    final flap = Path()
      ..moveTo(w * 0.355, h * 0.215)
      ..lineTo(w * 0.645, h * 0.215)
      ..lineTo(w * 0.500, h * 0.365)
      ..close();
    canvas.drawPath(flap, flapPaint);

    // 2. Bold geometric "M" monogram matching `Budget Mate / Identity`
    final mPath = Path()
      // Left outer top-left shoulder
      ..moveTo(w * 0.165, h * 0.305)
      ..lineTo(w * 0.295, h * 0.235)
      // Down into center valley
      ..lineTo(w * 0.500, h * 0.465)
      // Up to right inner shoulder
      ..lineTo(w * 0.705, h * 0.235)
      // Right outer top-right shoulder
      ..lineTo(w * 0.835, h * 0.305)
      // Down right outer leg
      ..lineTo(w * 0.785, h * 0.775)
      // Bottom right foot
      ..lineTo(w * 0.625, h * 0.775)
      // Up right inner leg
      ..lineTo(w * 0.645, h * 0.540)
      // Center bottom V point
      ..lineTo(w * 0.500, h * 0.680)
      // Left inner leg corner
      ..lineTo(w * 0.355, h * 0.540)
      // Down left inner leg
      ..lineTo(w * 0.375, h * 0.775)
      // Bottom left foot
      ..lineTo(w * 0.215, h * 0.775)
      ..close();

    canvas.drawPath(mPath, mPaint);
  }

  @override
  bool shouldRepaint(covariant _BudgetMateStandardMPainter oldDelegate) {
    return oldDelegate.mColor != mColor || oldDelegate.flapColor != flapColor;
  }
}

/// Official Budget Mate wordmark paired with the Standard "M" mark.
class BudgetMateLogo extends StatelessWidget {
  final double fontSize;
  final double letterSpacing;
  final Color color;
  final FontWeight fontWeight;
  final bool showMark;
  final double markSize;
  final BrandMarkVariant markVariant;

  const BudgetMateLogo({
    super.key,
    this.fontSize = 19,
    this.letterSpacing = -0.3,
    this.color = LedgerColors.primaryAction,
    this.fontWeight = FontWeight.w700,
    this.showMark = true,
    this.markSize = 28,
    this.markVariant = BrandMarkVariant.standard,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(
      AppBrand.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: 1.1,
      ),
    );

    if (!showMark) return text;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        BudgetMateMark(size: markSize, variant: markVariant),
        const SizedBox(width: 9),
        Flexible(child: text),
      ],
    );
  }
}

/// Backwards-compatible alias.
typedef SlateLogo = BudgetMateLogo;

/// Official Budget Mate Companion mascot supporting all 4 expressions from
/// `Budget Mate / Identity`: Welcome (waving), Guidance, Confirmed (checkmark),
/// and Shortfall (concerned).
class BudgetMateCompanion extends StatelessWidget {
  final double size;
  final CompanionExpression expression;

  const BudgetMateCompanion({
    super.key,
    this.size = 56,
    this.expression = CompanionExpression.guidance,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CompanionMascotPainter(expression: expression),
      ),
    );
  }
}

/// Backwards-compatible mascot widget name mapped to [BudgetMateCompanion].
class LedgerBirdMascot extends StatelessWidget {
  final double size;
  final CompanionExpression expression;

  const LedgerBirdMascot({
    super.key,
    this.size = 54,
    this.expression = CompanionExpression.guidance,
  });

  @override
  Widget build(BuildContext context) {
    return BudgetMateCompanion(size: size, expression: expression);
  }
}

class _CompanionMascotPainter extends CustomPainter {
  final CompanionExpression expression;

  const _CompanionMascotPainter({required this.expression});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const bodyBlue = Color(0xFF3E52DC);
    const bodyDark = Color(0xFF3042BC);
    const bodyHighlight = Color(0xFF5C6FE8);
    const faceCream = Color(0xFFFFF5E4);
    const blushLilac = Color(0xFFE3DBF5);
    const inkNavy = Color(0xFF283566);
    const envPaper = Color(0xFFFDF7EC);
    const envBorder = Color(0xFF8A8EA6);
    const envFlapShadow = Color(0xFFEEE5D5);

    Paint fill(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Slightly shift body left when waving so the raised right hand fits inside bounds
    final dx = expression == CompanionExpression.welcome ? -w * 0.06 : 0.0;

    // 1. Two rounded blue feet at bottom
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.27 + dx, h * 0.80, w * 0.43 + dx, h * 0.94),
        Radius.circular(w * 0.07),
      ),
      fill(bodyBlue),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.57 + dx, h * 0.80, w * 0.73 + dx, h * 0.94),
        Radius.circular(w * 0.07),
      ),
      fill(bodyBlue),
    );

    // 2. Waving right arm for Welcome expression
    if (expression == CompanionExpression.welcome) {
      final waveArm = Path()
        ..moveTo(w * 0.72 + dx, h * 0.62)
        ..cubicTo(
          w * 0.86 + dx,
          h * 0.58,
          w * 0.93 + dx,
          h * 0.46,
          w * 0.90 + dx,
          h * 0.35,
        );
      canvas.drawPath(waveArm, stroke(bodyBlue, w * 0.11));
      // Cream waving hand palm
      canvas.drawCircle(
        Offset(w * 0.90 + dx, h * 0.34),
        w * 0.055,
        fill(faceCream),
      );
      canvas.drawCircle(
        Offset(w * 0.90 + dx, h * 0.34),
        w * 0.055,
        stroke(bodyBlue, w * 0.018),
      );
    }

    // 3. Main dome hooded blue body
    final bodyPath = Path()
      ..moveTo(w * 0.18 + dx, h * 0.56)
      ..cubicTo(
        w * 0.18 + dx,
        h * 0.17,
        w * 0.30 + dx,
        h * 0.08,
        w * 0.50 + dx,
        h * 0.08,
      )
      ..cubicTo(
        w * 0.70 + dx,
        h * 0.08,
        w * 0.82 + dx,
        h * 0.17,
        w * 0.82 + dx,
        h * 0.56,
      )
      ..cubicTo(
        w * 0.82 + dx,
        h * 0.78,
        w * 0.72 + dx,
        h * 0.86,
        w * 0.50 + dx,
        h * 0.86,
      )
      ..cubicTo(
        w * 0.28 + dx,
        h * 0.86,
        w * 0.18 + dx,
        h * 0.78,
        w * 0.18 + dx,
        h * 0.56,
      )
      ..close();
    canvas.drawPath(bodyPath, fill(bodyBlue));

    // Subtle top-left glossy highlight arc
    final highlightPath = Path()
      ..moveTo(w * 0.24 + dx, h * 0.44)
      ..quadraticBezierTo(
        w * 0.25 + dx,
        h * 0.20,
        w * 0.45 + dx,
        h * 0.13,
      );
    canvas.drawPath(highlightPath, stroke(bodyHighlight, w * 0.045));

    // Subtle darker bottom rim shadow
    final bottomShade = Path()
      ..moveTo(w * 0.24 + dx, h * 0.79)
      ..quadraticBezierTo(
        w * 0.50 + dx,
        h * 0.86,
        w * 0.76 + dx,
        h * 0.79,
      );
    canvas.drawPath(bottomShade, stroke(bodyDark, w * 0.032));

    // 4. Warm cream rounded face opening
    final faceRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.29 + dx, h * 0.22, w * 0.71 + dx, h * 0.55),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(faceRect, fill(faceCream));

    // 5. Rosy lilac cheeks
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.37 + dx, h * 0.43),
        width: w * 0.07,
        height: h * 0.032,
      ),
      fill(blushLilac),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.63 + dx, h * 0.43),
        width: w * 0.07,
        height: h * 0.032,
      ),
      fill(blushLilac),
    );

    // 6. Facial expression details (Welcome, Guidance, Confirmed, Shortfall)
    final eyeStroke = stroke(inkNavy, w * 0.028);
    switch (expression) {
      case CompanionExpression.welcome:
        // Friendly bright dot eyes + warm smile
        canvas.drawCircle(
          Offset(w * 0.40 + dx, h * 0.37),
          w * 0.023,
          fill(inkNavy),
        );
        canvas.drawCircle(
          Offset(w * 0.60 + dx, h * 0.37),
          w * 0.023,
          fill(inkNavy),
        );
        final smile = Path()
          ..moveTo(w * 0.45 + dx, h * 0.445)
          ..quadraticBezierTo(
            w * 0.50 + dx,
            h * 0.495,
            w * 0.55 + dx,
            h * 0.445,
          );
        canvas.drawPath(smile, eyeStroke);

      case CompanionExpression.guidance:
        // Happy closed-arc eyes (^ ^) + gentle smile
        final leftEye = Path()
          ..moveTo(w * 0.365 + dx, h * 0.375)
          ..quadraticBezierTo(
            w * 0.40 + dx,
            h * 0.335,
            w * 0.435 + dx,
            h * 0.375,
          );
        final rightEye = Path()
          ..moveTo(w * 0.565 + dx, h * 0.375)
          ..quadraticBezierTo(
            w * 0.60 + dx,
            h * 0.335,
            w * 0.635 + dx,
            h * 0.375,
          );
        canvas.drawPath(leftEye, eyeStroke);
        canvas.drawPath(rightEye, eyeStroke);
        final smile = Path()
          ..moveTo(w * 0.45 + dx, h * 0.445)
          ..quadraticBezierTo(
            w * 0.50 + dx,
            h * 0.495,
            w * 0.55 + dx,
            h * 0.445,
          );
        canvas.drawPath(smile, eyeStroke);

      case CompanionExpression.confirmed:
        // Happy closed-arc eyes (^ ^) + cheerful open D-smile
        final leftEye = Path()
          ..moveTo(w * 0.365 + dx, h * 0.375)
          ..quadraticBezierTo(
            w * 0.40 + dx,
            h * 0.335,
            w * 0.435 + dx,
            h * 0.375,
          );
        final rightEye = Path()
          ..moveTo(w * 0.565 + dx, h * 0.375)
          ..quadraticBezierTo(
            w * 0.60 + dx,
            h * 0.335,
            w * 0.635 + dx,
            h * 0.375,
          );
        canvas.drawPath(leftEye, eyeStroke);
        canvas.drawPath(rightEye, eyeStroke);
        final openSmile = Path()
          ..moveTo(w * 0.445 + dx, h * 0.435)
          ..lineTo(w * 0.555 + dx, h * 0.435)
          ..quadraticBezierTo(
            w * 0.50 + dx,
            h * 0.51,
            w * 0.445 + dx,
            h * 0.435,
          )
          ..close();
        canvas.drawPath(openSmile, fill(inkNavy));

      case CompanionExpression.shortfall:
        // Concerned tilted eyebrows + dot eyes + small flat worried mouth
        canvas.drawLine(
          Offset(w * 0.36 + dx, h * 0.335),
          Offset(w * 0.43 + dx, h * 0.315),
          stroke(inkNavy, w * 0.022),
        );
        canvas.drawLine(
          Offset(w * 0.64 + dx, h * 0.335),
          Offset(w * 0.57 + dx, h * 0.315),
          stroke(inkNavy, w * 0.022),
        );
        canvas.drawCircle(
          Offset(w * 0.40 + dx, h * 0.38),
          w * 0.022,
          fill(inkNavy),
        );
        canvas.drawCircle(
          Offset(w * 0.60 + dx, h * 0.38),
          w * 0.022,
          fill(inkNavy),
        );
        canvas.drawLine(
          Offset(w * 0.46 + dx, h * 0.46),
          Offset(w * 0.54 + dx, h * 0.46),
          stroke(inkNavy, w * 0.026),
        );
    }

    // 7. Held cream budget envelope in front
    final envRect = Rect.fromLTRB(
      w * 0.29 + dx,
      h * 0.58,
      w * 0.71 + dx,
      h * 0.78,
    );
    final envRRect = RRect.fromRectAndRadius(
      envRect,
      Radius.circular(w * 0.032),
    );
    canvas.drawRRect(envRRect, fill(envPaper));

    // Envelope inner lower shadow fold
    final lowerFold = Path()
      ..moveTo(envRect.left, envRect.bottom)
      ..lineTo(envRect.center.dx, envRect.center.dy - h * 0.01)
      ..lineTo(envRect.right, envRect.bottom)
      ..close();
    canvas.drawPath(lowerFold, fill(envFlapShadow));

    // Envelope top flap V lines
    final flapLines = Path()
      ..moveTo(envRect.left + w * 0.015, envRect.top + h * 0.015)
      ..lineTo(envRect.center.dx, envRect.center.dy + h * 0.015)
      ..lineTo(envRect.right - w * 0.015, envRect.top + h * 0.015);
    canvas.drawPath(flapLines, stroke(envBorder, w * 0.018));
    canvas.drawRRect(envRRect, stroke(envBorder, w * 0.02));

    // Confirmed expression: blue circular checkmark seal on envelope!
    if (expression == CompanionExpression.confirmed) {
      final sealCenter = Offset(envRect.center.dx, envRect.center.dy + h * 0.01);
      final sealR = w * 0.085;
      canvas.drawCircle(sealCenter, sealR, fill(bodyBlue));
      final check = Path()
        ..moveTo(sealCenter.dx - sealR * 0.42, sealCenter.dy)
        ..lineTo(sealCenter.dx - sealR * 0.10, sealCenter.dy + sealR * 0.34)
        ..lineTo(sealCenter.dx + sealR * 0.46, sealCenter.dy - sealR * 0.32);
      canvas.drawPath(check, stroke(Colors.white, w * 0.025));
    }

    // 8. Cute little cream hands gripping envelope sides
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.29 + dx, h * 0.675),
        width: w * 0.09,
        height: h * 0.095,
      ),
      fill(faceCream),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.29 + dx, h * 0.675),
        width: w * 0.09,
        height: h * 0.095,
      ),
      stroke(bodyBlue, w * 0.022),
    );

    if (expression != CompanionExpression.welcome) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.71 + dx, h * 0.675),
          width: w * 0.09,
          height: h * 0.095,
        ),
        fill(faceCream),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.71 + dx, h * 0.675),
          width: w * 0.09,
          height: h * 0.095,
        ),
        stroke(bodyBlue, w * 0.022),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CompanionMascotPainter oldDelegate) {
    return oldDelegate.expression != expression;
  }
}

/// Soft lavender (`#EEF1FE`) or soft rose (`#FEF2F2`) Companion callout banner
/// matching `Web/Overview.png`, `Web/Record expense.png`, `Web/Spending Check.png`,
/// `Web/Monthly review.png`, `Web/Move budget.png`, and `Web/Transfer money.png`.
class LedgerGuidanceBanner extends StatelessWidget {
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final bool isCaution;
  final CompanionExpression? expression;

  const LedgerGuidanceBanner({
    super.key,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onActionTap,
    this.isCaution = false,
    this.expression,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isCaution ? LedgerColors.cautionSurface : LedgerColors.guidance;
    final border =
        isCaution ? LedgerColors.cautionBorder : LedgerColors.guidanceBorder;
    final linkColor =
        isCaution ? LedgerColors.shortfall : LedgerColors.primaryAction;
    final effectiveExpression = expression ??
        (isCaution
            ? CompanionExpression.shortfall
            : CompanionExpression.guidance);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          BudgetMateCompanion(
            size: 50,
            expression: effectiveExpression,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LedgerColors.text,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: LedgerColors.secondaryText,
                    height: 1.38,
                  ),
                ),
                if (actionLabel != null && onActionTap != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onActionTap,
                    child: Text(
                      actionLabel!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: linkColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
