import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Smooth staggered fade + upward slide wrapper driven by a parent animation.
class StaggeredFadeSlide extends StatelessWidget {
  final Animation<double> animation;
  final double slideOffsetY;
  final Widget child;

  const StaggeredFadeSlide({
    super.key,
    required this.animation,
    this.slideOffsetY = 18.0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * slideOffsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Zero-duration route transition used when both outgoing and incoming screens
/// meet at a 100% full-screen brand-indigo canvas (Splash -> Login, Login <-> Register),
/// guaranteeing zero flash or competing route motion.
class InstantBlackRoute<T> extends PageRouteBuilder<T> {
  InstantBlackRoute({required Widget page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          opaque: true,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return child;
          },
        );
}

/// Smooth brand-indigo-to-content reveal transition used after the liquid
/// curtain closes over Login/Sign Up to reveal the Home dashboard.
class BlackRevealRoute<T> extends PageRouteBuilder<T> {
  BlackRevealRoute({required Widget page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          opaque: true,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final fade = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            final scale = Tween<double>(begin: 0.985, end: 1.0).animate(fade);

            return ColoredBox(
              color: LedgerColors.primaryAction,
              child: FadeTransition(
                opacity: fade,
                child: ScaleTransition(
                  scale: scale,
                  child: child,
                ),
              ),
            );
          },
        );
}
