import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_transitions.dart';
import '../widgets/curved_header_curtain.dart';
import '../widgets/morphing_auth_button.dart';
import '../widgets/slate_logo.dart';
import '../widgets/slate_text_field.dart';
import '../widgets/social_auth_row.dart';
import 'home_screen.dart';
import 'register_screen.dart';

/// Kept for backwards compatibility if referenced elsewhere.
typedef BudgetMateSlideRouteTransition = BlackRevealRoute<void>;
typedef BudgetMateRouteTransition = BlackRevealRoute<void>;

/// Original animated Login screen for Budget Mate re-themed in Royal Indigo Blue:
/// - Waits for first 2 full-indigo frames before launching the 840ms bottom-to-top
///   liquid curved wave so the full rise is silky smooth.
/// - Staggered fade + slide reveal of Budget Mate Standard "M" header, heading,
///   inputs, Royal Indigo pill button, and left-to-right popping social icons.
/// - Morphing Royal Indigo pill submit button with 3D two-dot orbiting loader and
///   liquid indigo exit curtain dropping over the stationary form.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  late final AnimationController _waveEnterController;
  late final AnimationController _contentEnterController;
  late final AnimationController _exitController;

  late final Animation<double> _waveEnterCurve;

  late final Animation<double> _headerReveal;
  late final Animation<double> _titleReveal;
  late final Animation<double> _emailReveal;
  late final Animation<double> _passwordReveal;
  late final Animation<double> _buttonReveal;
  late final Animation<double> _orReveal;
  late final Animation<double> _facebookReveal;
  late final Animation<double> _googleReveal;
  late final Animation<double> _appleReveal;
  late final Animation<double> _footerReveal;

  late final Animation<double> _waveExitCurve;
  late final Animation<double> _headerExitFade;

  Timer? _waveStartTimer;
  Timer? _contentStartTimer;

  String? _emailError;
  String? _passwordError;
  bool _hasAttemptedSubmit = false;
  bool _isSubmitting = false;
  bool _isTransitioning = false;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(AppTheme.darkHeaderOverlay);

    _waveEnterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 840),
    );

    _contentEnterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1080),
    );

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    _waveEnterCurve = CurvedAnimation(
      parent: _waveEnterController,
      curve: const Cubic(0.32, 0.0, 0.18, 1.0),
    );

    _headerReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.00, 0.30, curve: Curves.easeOutCubic),
    );
    _titleReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.12, 0.40, curve: Curves.easeOutCubic),
    );
    _emailReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.20, 0.48, curve: Curves.easeOutCubic),
    );
    _passwordReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.28, 0.56, curve: Curves.easeOutCubic),
    );
    _buttonReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.38, 0.66, curve: Curves.easeOutCubic),
    );
    _orReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.50, 0.70, curve: Curves.easeOut),
    );

    _facebookReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.54, 0.76, curve: Curves.easeOutBack),
    );
    _googleReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.62, 0.84, curve: Curves.easeOutBack),
    );
    _appleReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.70, 0.92, curve: Curves.easeOutBack),
    );

    _footerReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.76, 1.00, curve: Curves.easeOutCubic),
    );

    _waveExitCurve = CurvedAnimation(
      parent: _exitController,
      curve: const Cubic(0.55, 0.0, 0.82, 0.28),
    );
    _headerExitFade = CurvedAnimation(
      parent: _exitController,
      curve: const Interval(0.20, 0.72, curve: Curves.easeIn),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _waveStartTimer = Timer(const Duration(milliseconds: 90), () {
          if (!mounted) return;
          _waveEnterController.forward();
          _contentStartTimer = Timer(const Duration(milliseconds: 440), () {
            if (mounted) _contentEnterController.forward();
          });
        });
      });
    });
  }

  @override
  void dispose() {
    _waveStartTimer?.cancel();
    _contentStartTimer?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _waveEnterController.dispose();
    _contentEnterController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  bool _validateFields() {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    String? emailErr;
    String? passErr;

    if (email.isEmpty) {
      emailErr = 'Please enter your email';
    } else if (!AuthService.isValidEmail(email)) {
      emailErr = 'Please enter a valid email address';
    }

    if (password.isEmpty) {
      passErr = 'Please enter your password';
    } else if (password.length < 4) {
      passErr = 'Password must be at least 4 characters';
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });

    return emailErr == null && passErr == null;
  }

  Future<void> _handleLogin() async {
    if (_isSubmitting || _isTransitioning) return;

    FocusScope.of(context).unfocus();
    _hasAttemptedSubmit = true;

    if (!_validateFields()) {
      HapticFeedback.selectionClick();
      return;
    }

    setState(() => _isSubmitting = true);

    await Future<void>.delayed(const Duration(milliseconds: 1150));
    if (!mounted) return;

    final result = AuthService.instance.login(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!result.success) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _passwordError = result.errorMessage;
      });
      return;
    }

    await _sweepCurtainAndNavigateToHome();
  }

  Future<void> _handleSocialLogin(String provider) async {
    if (_isSubmitting || _isTransitioning) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _emailError = null;
      _passwordError = null;
      _isSubmitting = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 1050));
    if (!mounted) return;

    AuthService.instance.loginWithProvider(provider);
    await _sweepCurtainAndNavigateToHome();
  }

  Future<void> _sweepCurtainAndNavigateToHome() async {
    if (!mounted || _isTransitioning) return;
    setState(() => _isTransitioning = true);

    _exitController.duration = const Duration(milliseconds: 480);
    await _exitController.forward(from: 0.0);
    if (!mounted) return;

    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;

    SystemChrome.setSystemUIOverlayStyle(AppTheme.lightScreenOverlay);
    Navigator.of(context).pushReplacement(
      BlackRevealRoute<void>(page: const HomeScreen()),
    );
  }

  Future<void> _navigateToRegister() async {
    if (_isSubmitting || _isTransitioning) return;

    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => _isTransitioning = true);

    _exitController.duration = const Duration(milliseconds: 420);
    await _exitController.forward(from: 0.0);
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      InstantBlackRoute<void>(page: const RegisterScreen()),
    );
  }

  void _openForgotPasswordSheet() {
    if (_isSubmitting || _isTransitioning) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    String? sheetError;
    bool sending = false;
    bool sent = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LedgerColors.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 14,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: LedgerColors.divider,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Reset password',
                      style: TextStyle(
                        color: LedgerColors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Enter your email and we will send you a password reset link.',
                      style: TextStyle(
                        color: LedgerColors.secondaryText,
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SlateTextField(
                      label: 'Email',
                      hintText: 'Enter your email',
                      controller: resetEmailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      enabled: !sending && !sent,
                      errorText: sheetError,
                      onChanged: (_) {
                        if (sheetError != null) {
                          setModalState(() => sheetError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    if (sent)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: LedgerColors.guidance,
                          borderRadius: BorderRadius.circular(14),
                          border:
                              Border.all(color: LedgerColors.guidanceBorder),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: LedgerColors.primaryAction,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Reset link sent! Check your inbox.',
                                style: TextStyle(
                                  color: LedgerColors.text,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      MorphingAuthButton(
                        label: 'Send reset link',
                        isLoading: sending,
                        onPressed: () async {
                          final value = resetEmailController.text.trim();
                          if (value.isEmpty ||
                              !AuthService.isValidEmail(value)) {
                            setModalState(
                              () => sheetError =
                                  'Please enter a valid email address',
                            );
                            return;
                          }
                          setModalState(() => sending = true);
                          await Future<void>.delayed(
                            const Duration(milliseconds: 950),
                          );
                          if (!context.mounted) return;
                          setModalState(() {
                            sending = false;
                            sent = true;
                          });
                          await Future<void>.delayed(
                            const Duration(milliseconds: 900),
                          );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      Future<void>.delayed(
        const Duration(milliseconds: 400),
        resetEmailController.dispose,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    final formTopOffset = (screenSize.height * 0.312).clamp(176.0, 295.0);
    final headerTextTop = safeTop + (screenSize.height * 0.036).clamp(16.0, 38.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkHeaderOverlay,
      child: Scaffold(
        backgroundColor: LedgerColors.page,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Scrollable cool-slate Login form body
            AbsorbPointer(
              absorbing: _isTransitioning,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: viewInsetsBottom),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 460,
                          minHeight: constraints.maxHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(height: formTopOffset),

                                  // "Login" title
                                  StaggeredFadeSlide(
                                    animation: _titleReveal,
                                    slideOffsetY: 16,
                                    child: const Text(
                                      'Login',
                                      style: TextStyle(
                                        color: LedgerColors.text,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.4,
                                        height: 1.15,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),

                                  // Email input
                                  StaggeredFadeSlide(
                                    animation: _emailReveal,
                                    slideOffsetY: 18,
                                    child: SlateTextField(
                                      label: 'Email',
                                      hintText: 'Enter your email',
                                      controller: _emailController,
                                      focusNode: _emailFocus,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      fieldHeight: 50,
                                      enabled: !_isSubmitting,
                                      errorText: _emailError,
                                      onChanged: (_) {
                                        if (_hasAttemptedSubmit ||
                                            _emailError != null) {
                                          _validateFields();
                                        }
                                      },
                                      onSubmitted: (_) =>
                                          _passwordFocus.requestFocus(),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Password input + Forgot password?
                                  StaggeredFadeSlide(
                                    animation: _passwordReveal,
                                    slideOffsetY: 18,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        SlateTextField(
                                          label: 'Password',
                                          hintText: '••••••••',
                                          controller: _passwordController,
                                          focusNode: _passwordFocus,
                                          isPassword: true,
                                          textInputAction: TextInputAction.done,
                                          fieldHeight: 50,
                                          enabled: !_isSubmitting,
                                          errorText: _passwordError,
                                          onChanged: (_) {
                                            if (_hasAttemptedSubmit ||
                                                _passwordError != null) {
                                              _validateFields();
                                            }
                                          },
                                          onSubmitted: (_) => _handleLogin(),
                                        ),
                                        const SizedBox(height: 10),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: _openForgotPasswordSheet,
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(
                                                vertical: 2,
                                                horizontal: 2,
                                              ),
                                              child: Text(
                                                'Forgot password?',
                                                style: TextStyle(
                                                  color: LedgerColors
                                                      .primaryAction,
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 20),

                                  // Morphing Royal Indigo pill Login button
                                  StaggeredFadeSlide(
                                    animation: _buttonReveal,
                                    slideOffsetY: 16,
                                    child: MorphingAuthButton(
                                      label: 'Login',
                                      isLoading: _isSubmitting,
                                      onPressed: _handleLogin,
                                    ),
                                  ),
                                  const SizedBox(height: 22),

                                  // Minimalist "Or"
                                  FadeTransition(
                                    opacity: _orReveal,
                                    child: const Center(
                                      child: Text(
                                        'Or',
                                        style: TextStyle(
                                          color: LedgerColors.mutedText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),

                                  // Sequentially popping Facebook, Google, Apple circles
                                  SocialAuthRow(
                                    facebookAnimation: _facebookReveal,
                                    googleAnimation: _googleReveal,
                                    appleAnimation: _appleReveal,
                                    enabled:
                                        !_isSubmitting && !_isTransitioning,
                                    onProviderTap: _handleSocialLogin,
                                  ),
                                  const SizedBox(height: 24),
                                ],
                              ),

                              // Bottom "Don't have an account? Sign up"
                              SafeArea(
                                top: false,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: StaggeredFadeSlide(
                                    animation: _footerReveal,
                                    slideOffsetY: 8,
                                    child: Center(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: _navigateToRegister,
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                          child: Text.rich(
                                            TextSpan(
                                              text: "Don't have an account? ",
                                              style: TextStyle(
                                                color: LedgerColors.mutedText,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w400,
                                              ),
                                              children: [
                                                TextSpan(
                                                  text: 'Sign up',
                                                  style: TextStyle(
                                                    color: LedgerColors
                                                        .primaryAction,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // 2. Sweeping liquid Royal Indigo curved top header & exit curtain
            AnimatedBuilder(
              animation: Listenable.merge([
                _waveEnterController,
                _exitController,
              ]),
              builder: (context, _) {
                final curtainDrop = _exitController.value > 0.0
                    ? _waveExitCurve.value
                    : (1.0 - _waveEnterCurve.value);

                return CurvedHeaderCurtain(curtainDrop: curtainDrop);
              },
            ),

            // 3. Budget Mate On-Dark "M" logo + subtitle inside the Royal Indigo curve
            Positioned(
              top: headerTextTop,
              left: 24,
              right: 24,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _headerReveal,
                    _headerExitFade,
                  ]),
                  builder: (context, child) {
                    final t = _headerReveal.value.clamp(0.0, 1.0);
                    final exitAlpha =
                        1.0 - _headerExitFade.value.clamp(0.0, 1.0);
                    final opacity = (t * exitAlpha).clamp(0.0, 1.0);

                    return Opacity(
                      opacity: opacity,
                      child: Transform.translate(
                        offset: Offset(0, (1.0 - t) * 12.0),
                        child: child,
                      ),
                    );
                  },
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BudgetMateLogo(
                        fontSize: 21,
                        letterSpacing: -0.2,
                        color: Colors.white,
                        markSize: 30,
                        markVariant: BrandMarkVariant.onDark,
                      ),
                      SizedBox(height: 8),
                      Text(
                        AppBrand.loginSubtitle,
                        style: TextStyle(
                          color: Color(0xFFD8E0FC),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
