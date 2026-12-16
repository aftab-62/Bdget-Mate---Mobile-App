import 'package:flutter/material.dart';
import '../models/budget_models.dart';

/// Mechanical odometer / slot-wheel rolling balance widget.
///
/// On Login, app open, or app resume ([replayToken] increments), all digits spin
/// at a silky, readable mechanical cadence for ~1.15s and then decelerate and
/// lock into their exact final digits one by one from left to right over ~2.35s.
/// Subsequent live balance mutations (income/expense/split) perform a crisp
/// ~850ms update roll.
class RollingBalanceText extends StatefulWidget {
  final double amount;
  final String currency;
  final bool hidden;
  final TextStyle style;
  final int replayToken;
  final Duration initialDelay;
  final Duration rollDuration;

  const RollingBalanceText({
    super.key,
    required this.amount,
    required this.currency,
    required this.style,
    this.hidden = false,
    this.replayToken = 0,
    this.initialDelay = const Duration(milliseconds: 360),
    this.rollDuration = const Duration(milliseconds: 2350),
  });

  @override
  State<RollingBalanceText> createState() => _RollingBalanceTextState();
}

class _RollingBalanceTextState extends State<RollingBalanceText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _fromAmount = 0.0;
  double _activeDelayFraction = 0.0;
  bool _isFullOdometerSpin = true;
  bool _pendingFullRoll = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.initialDelay + widget.rollDuration,
    );
    _scheduleFullRoll(waitForPostFrame: true);
  }

  void _scheduleFullRoll({required bool waitForPostFrame}) {
    _isFullOdometerSpin = true;
    _fromAmount = 0.0;

    if (widget.hidden) {
      _pendingFullRoll = false;
      _activeDelayFraction = 0.0;
      _controller.value = 1.0;
      return;
    }

    final totalMs =
        widget.initialDelay.inMilliseconds + widget.rollDuration.inMilliseconds;
    _activeDelayFraction =
        totalMs > 0 ? (widget.initialDelay.inMilliseconds / totalMs) : 0.0;
    _controller.duration = Duration(milliseconds: totalMs > 0 ? totalMs : 1);
    _controller.value = 0.0;

    if (waitForPostFrame) {
      _pendingFullRoll = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pendingFullRoll = false;
        if (mounted && !widget.hidden) {
          _controller.forward(from: 0.0);
        }
      });
    } else {
      _pendingFullRoll = false;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant RollingBalanceText oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.hidden && !oldWidget.hidden) {
      _pendingFullRoll = false;
      _controller.value = 1.0;
      return;
    }

    if (widget.replayToken != oldWidget.replayToken) {
      _scheduleFullRoll(waitForPostFrame: true);
      return;
    }

    if (!widget.hidden && oldWidget.hidden) {
      // Unhiding balances gives a sleek odometer reveal
      _pendingFullRoll = false;
      _isFullOdometerSpin = true;
      _activeDelayFraction = 0.0;
      _controller.duration = const Duration(milliseconds: 1450);
      _controller.forward(from: 0.0);
      return;
    }

    if (!widget.hidden && (widget.amount - oldWidget.amount).abs() > 0.01) {
      // If the full 2.35s entrance odometer roll is currently pending or in
      // progress (e.g., SharedPreferences hydrated saved data right after
      // HomeScreen mounted), NEVER hijack or shorten it — let the running
      // 2.35s spin seamlessly lock onto the newly hydrated amount!
      if (_isFullOdometerSpin &&
          (_pendingFullRoll ||
              (_controller.isAnimating && _controller.value < 0.70))) {
        return;
      }

      // Live balance mutation (Add Income / Add Expense / Split) -> smooth roll
      _pendingFullRoll = false;
      _fromAmount = oldWidget.amount;
      _isFullOdometerSpin = false;
      _activeDelayFraction = 0.0;
      _controller.duration = const Duration(milliseconds: 850);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDigitsOnly(double value) {
    final raw = value.abs().toStringAsFixed(0);
    return raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedFull = formatCurrency(
      widget.amount,
      currency: widget.currency,
      hidden: widget.hidden,
    );

    final fontSize = widget.style.fontSize ?? 32.0;
    // Generous vertical slot height prevents edge feathering from clipping
    // glyph tops/bottoms and keeps outgoing/incoming digits cleanly separated.
    final drumHeight = fontSize * 1.42;
    final stepHeight = fontSize * 1.24;

    if (widget.hidden) {
      return SizedBox(
        height: drumHeight,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            formattedFull,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: widget.style.copyWith(height: 1.15),
          ),
        ),
      );
    }

    final signPrefix = widget.amount < 0 ? '-' : '';
    final prefixText = '$signPrefix${widget.currency} ';
    final targetFormatted = _formatDigitsOnly(widget.amount);
    final oldFormatted = _formatDigitsOnly(_fromAmount);

    final chars = targetFormatted.split('');
    final digitIndices = <int>[];
    for (int i = 0; i < chars.length; i++) {
      if (RegExp(r'^\d$').hasMatch(chars[i])) {
        digitIndices.add(i);
      }
    }
    final digitCount = digitIndices.length;
    final baseStyle = widget.style.copyWith(height: 1.15);

    return Semantics(
      label: formattedFull,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final rawT = _controller.value;
            final double t;
            if (_activeDelayFraction <= 0.0) {
              t = rawT;
            } else if (rawT <= _activeDelayFraction) {
              t = 0.0;
            } else {
              t = ((rawT - _activeDelayFraction) /
                      (1.0 - _activeDelayFraction))
                  .clamp(0.0, 1.0);
            }

            final isComplete = rawT >= 0.999;

            // Once settled, render crisp plain Text at identical height so
            // there is zero vertical shift and widget tests match cleanly.
            if (isComplete) {
              return SizedBox(
                height: drumHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formattedFull,
                    maxLines: 1,
                    style: baseStyle,
                  ),
                ),
              );
            }

            int digitOrdinal = 0;
            final children = <Widget>[
              Text(prefixText, style: baseStyle),
            ];

            for (int i = 0; i < chars.length; i++) {
              final ch = chars[i];
              final parsedDigit = int.tryParse(ch);

              if (parsedDigit == null) {
                children.add(Text(ch, style: baseStyle));
              } else {
                final k = digitOrdinal;
                digitOrdinal++;

                // Staggered lock-in over 2.35s:
                // - All digits spin together smoothly for ~1.15s (t = 0.00..0.49)
                // - Then lock dramatically one by one left-to-right (0.49..1.00)
                //   (~240ms apart per digit for 6-digit balances)
                final double lockEnd;
                if (digitCount <= 1) {
                  lockEnd = 1.0;
                } else if (_isFullOdometerSpin) {
                  lockEnd = 0.49 + (0.51 * k / (digitCount - 1));
                } else {
                  lockEnd = 0.60 + (0.40 * k / (digitCount - 1));
                }

                final localLinear = (t / lockEnd).clamp(0.0, 1.0);
                // Silky luxury odometer curve: gentle acceleration into smooth
                // long deceleration right onto the target digit.
                final localCurved = const Cubic(0.20, 0.86, 0.22, 1.0)
                    .transform(localLinear);

                int startDigit;
                if (_isFullOdometerSpin) {
                  // Deterministic offset start digits so balance never flashes
                  // a fake all-zero "000,000" while rolling in.
                  startDigit = (parsedDigit + 4 + k * 2) % 10;
                } else {
                  startDigit = 0;
                  final oldDigits = oldFormatted.replaceAll(',', '');
                  final targetDigits = targetFormatted.replaceAll(',', '');
                  final offset = oldDigits.length - targetDigits.length;
                  final oldIdx = k + offset;
                  if (oldIdx >= 0 && oldIdx < oldDigits.length) {
                    startDigit = int.tryParse(oldDigits[oldIdx]) ?? 0;
                  }
                }

                // Balanced, readable mechanical revolutions (~16-20 digits/sec
                // peak, gliding smoothly down to 1 digit/sec at lock-in).
                final int fullRevolutions = _isFullOdometerSpin
                    ? (2 + (k ~/ 2))
                    : 1;
                final int deltaToTarget =
                    (parsedDigit - startDigit + 10) % 10;
                final double totalSteps =
                    (fullRevolutions * 10 + deltaToTarget).toDouble();

                final double drumPos = startDigit + localCurved * totalSteps;
                final int currDigit = drumPos.floor() % 10;
                final int nextDigit = (currDigit + 1) % 10;
                final double frac = drumPos - drumPos.floor();
                final bool locked = localLinear >= 0.999;

                // Subtle crisp micro-settle pop right as each digit locks in
                double lockScale = 1.0;
                if (locked && _isFullOdometerSpin && t > lockEnd) {
                  final postLock = ((t - lockEnd) / 0.06).clamp(0.0, 1.0);
                  // Gentle 1.00 -> 1.045 -> 1.00 breath
                  final arch = 4.0 * postLock * (1.0 - postLock);
                  lockScale = 1.0 + 0.045 * arch;
                }

                children.add(
                  _OdometerDigitDrum(
                    currDigit: locked ? parsedDigit : currDigit,
                    nextDigit: nextDigit,
                    fraction: locked ? 0.0 : frac,
                    drumHeight: drumHeight,
                    stepHeight: stepHeight,
                    style: baseStyle,
                    isRolling: !locked,
                    lockScale: lockScale,
                  ),
                );
              }
            }

            return SizedBox(
              height: drumHeight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: children,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OdometerDigitDrum extends StatelessWidget {
  final int currDigit;
  final int nextDigit;
  final double fraction;
  final double drumHeight;
  final double stepHeight;
  final TextStyle style;
  final bool isRolling;
  final double lockScale;

  const _OdometerDigitDrum({
    required this.currDigit,
    required this.nextDigit,
    required this.fraction,
    required this.drumHeight,
    required this.stepHeight,
    required this.style,
    required this.isRolling,
    required this.lockScale,
  });

  @override
  Widget build(BuildContext context) {
    if (!isRolling) {
      Widget lockedDigit = Text('$currDigit', style: style);
      if (lockScale != 1.0) {
        lockedDigit = Transform.scale(scale: lockScale, child: lockedDigit);
      }
      return SizedBox(
        height: drumHeight,
        child: Center(child: lockedDigit),
      );
    }

    final rollingStyle = style.copyWith(
      color: (style.color ?? Colors.white).withValues(alpha: 0.90),
    );

    final slot = ClipRect(
      child: SizedBox(
        height: drumHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Invisible reference glyph keeps exact width rock-steady while spinning
            Opacity(
              opacity: 0.0,
              child: Text('8', style: style),
            ),
            Transform.translate(
              offset: Offset(0, -fraction * stepHeight),
              child: Opacity(
                opacity: (1.0 - fraction * 0.85).clamp(0.0, 1.0),
                child: Text('$currDigit', style: rollingStyle),
              ),
            ),
            Transform.translate(
              offset: Offset(0, (1.0 - fraction) * stepHeight),
              child: Opacity(
                opacity: (0.15 + fraction * 0.85).clamp(0.0, 1.0),
                child: Text('$nextDigit', style: rollingStyle),
              ),
            ),
          ],
        ),
      ),
    );

    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
        stops: [0.0, 0.14, 0.86, 1.0],
      ).createShader(bounds),
      child: slot,
    );
  }
}
