import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_transitions.dart';
import '../widgets/slate_logo.dart';
import 'login_screen.dart';

/// Animated Royal Indigo Splash screen for Budget Mate:
/// 1. Waits for the first frame so cold-start shader warmup never drops frames.
/// 2. Smoothly fades in the Budget Mate Standard "M" emblem (On Dark), wordmark, and tagline.
/// 3. Holds cleanly on Royal Indigo (`#3E52DC`), then plays the signature staggered
///    slide-right + fade-out exit before launching the sweeping Login wave.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _markFadeIn;
  late final Animation<double> _markScaleIn;
  late final Animation<double> _wordmarkFadeIn;
  late final Animation<double> _subtitleFadeIn;
  late final Animation<double> _subtitleSlideInY;

  late final Animation<double> _markExitProgress;
  late final Animation<double> _wordmarkExitProgress;
  late final Animation<double> _subtitleExitProgress;

  Timer? _startTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(AppTheme.pureBlackOverlay);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2450),
    );

    _markFadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.00, 0.22, curve: Curves.easeOut),
    );
    _markScaleIn = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.25, curve: Curves.easeOutCubic),
      ),
    );

    _wordmarkFadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.06, 0.28, curve: Curves.easeOut),
    );

    _subtitleFadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.13, 0.35, curve: Curves.easeOut),
    );
    _subtitleSlideInY = Tween<double>(begin: 8.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.13, 0.35, curve: Curves.easeOutCubic),
      ),
    );

    // Signature staggered slide-right + fade-out exit
    _markExitProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.74, 0.90, curve: Curves.easeInCubic),
    );
    _wordmarkExitProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.77, 0.93, curve: Curves.easeInCubic),
    );
    _subtitleExitProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.81, 0.96, curve: Curves.easeInCubic),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && !_navigated) {
        _navigated = true;
        Navigator.of(context).pushReplacement(
          InstantBlackRoute<void>(page: const LoginScreen()),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startTimer = Timer(const Duration(milliseconds: 80), () {
        if (mounted) _controller.forward();
      });
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.pureBlackOverlay,
      child: Scaffold(
        backgroundColor: LedgerColors.primaryAction,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final markExit = _markExitProgress.value;
                final wordExit = _wordmarkExitProgress.value;
                final subExit = _subtitleExitProgress.value;

                final markOpacity =
                    (_markFadeIn.value * (1.0 - markExit)).clamp(0.0, 1.0);
                final wordOpacity =
                    (_wordmarkFadeIn.value * (1.0 - wordExit)).clamp(0.0, 1.0);
                final subOpacity =
                    (_subtitleFadeIn.value * (1.0 - subExit)).clamp(0.0, 1.0);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: markOpacity,
                      child: Transform.translate(
                        offset: Offset(markExit * 62.0, 0),
                        child: Transform.scale(
                          scale: _markScaleIn.value,
                          child: const BudgetMateMark.onDark(size: 62),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: wordOpacity,
                      child: Transform.translate(
                        offset: Offset(wordExit * 54.0, 0),
                        child: const BudgetMateLogo(
                          fontSize: 25,
                          letterSpacing: 0.4,
                          color: Colors.white,
                          showMark: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: subOpacity,
                      child: Transform.translate(
                        offset: Offset(subExit * 44.0, _subtitleSlideInY.value),
                        child: const Text(
                          AppBrand.splashTagline,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFD8E0FC),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
