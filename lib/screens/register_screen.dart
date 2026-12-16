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
import 'login_screen.dart';

/// Original animated Registration (Sign Up) screen for Budget Mate re-themed in
/// Royal Indigo Blue: exact bottom-to-top liquid wave entrance, staggered form
/// reveal, morphing two-dot orbiting pill button, and Royal Indigo exit curtain.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  late final AnimationController _waveEnterController;
  late final AnimationController _contentEnterController;
  late final AnimationController _exitController;

  late final Animation<double> _waveEnterCurve;
  late final Animation<double> _headerReveal;
  late final Animation<double> _titleReveal;
  late final Animation<double> _nameReveal;
  late final Animation<double> _emailReveal;
  late final Animation<double> _passwordReveal;
  late final Animation<double> _confirmReveal;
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

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  bool _hasAttemptedSubmit = false;
  bool _isSubmitting = false;
  bool _isTransitioning = false;

  static const double _headerScale = 0.86;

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
      duration: const Duration(milliseconds: 1140),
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
      curve: const Interval(0.00, 0.28, curve: Curves.easeOutCubic),
    );
    _titleReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.10, 0.36, curve: Curves.easeOutCubic),
    );
    _nameReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.16, 0.42, curve: Curves.easeOutCubic),
    );
    _emailReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.24, 0.50, curve: Curves.easeOutCubic),
    );
    _passwordReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.32, 0.58, curve: Curves.easeOutCubic),
    );
    _confirmReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.40, 0.65, curve: Curves.easeOutCubic),
    );
    _buttonReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.48, 0.72, curve: Curves.easeOutCubic),
    );
    _orReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.56, 0.74, curve: Curves.easeOut),
    );
    _facebookReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.60, 0.79, curve: Curves.easeOutBack),
    );
    _googleReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.67, 0.86, curve: Curves.easeOutBack),
    );
    _appleReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.74, 0.93, curve: Curves.easeOutBack),
    );
    _footerReveal = CurvedAnimation(
      parent: _contentEnterController,
      curve: const Interval(0.80, 1.00, curve: Curves.easeOutCubic),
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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _waveEnterController.dispose();
    _contentEnterController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  bool _validateFields() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();

    String? nameErr;
    String? emailErr;
    String? passErr;
    String? confirmErr;

    if (name.isEmpty) {
      nameErr = 'Please enter your full name';
    } else if (name.length < 2) {
      nameErr = 'Name must be at least 2 characters';
    }

    if (email.isEmpty) {
      emailErr = 'Please enter your email';
    } else if (!AuthService.isValidEmail(email)) {
      emailErr = 'Please enter a valid email address';
    }

    if (password.isEmpty) {
      passErr = 'Please create a password';
    } else if (password.length < 4) {
      passErr = 'Password must be at least 4 characters';
    }

    if (confirm.isEmpty) {
      confirmErr = 'Please confirm your password';
    } else if (confirm != password) {
      confirmErr = 'Passwords do not match';
    }

    setState(() {
      _nameError = nameErr;
      _emailError = emailErr;
      _passwordError = passErr;
      _confirmError = confirmErr;
    });

    return nameErr == null &&
        emailErr == null &&
        passErr == null &&
        confirmErr == null;
  }

  Future<void> _handleRegister() async {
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

    final result = AuthService.instance.register(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!result.success) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _emailError = result.errorMessage;
      });
      return;
    }

    await _sweepCurtainAndNavigateToHome();
  }

  Future<void> _handleSocialSignUp(String provider) async {
    if (_isSubmitting || _isTransitioning) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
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

  Future<void> _navigateToLogin() async {
    if (_isSubmitting || _isTransitioning) return;

    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => _isTransitioning = true);

    _exitController.duration = const Duration(milliseconds: 420);
    await _exitController.forward(from: 0.0);
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      InstantBlackRoute<void>(page: const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    final formTopOffset = (screenSize.height * 0.268).clamp(152.0, 255.0);
    final headerTextTop = safeTop + (screenSize.height * 0.028).clamp(12.0, 30.0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _navigateToLogin();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.darkHeaderOverlay,
        child: Scaffold(
          backgroundColor: LedgerColors.page,
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Scrollable Registration form body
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(height: formTopOffset),

                                    // "Sign up" heading
                                    StaggeredFadeSlide(
                                      animation: _titleReveal,
                                      slideOffsetY: 16,
                                      child: const Text(
                                        'Sign up',
                                        style: TextStyle(
                                          color: LedgerColors.text,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),

                                    // Full Name
                                    StaggeredFadeSlide(
                                      animation: _nameReveal,
                                      slideOffsetY: 18,
                                      child: SlateTextField(
                                        label: 'Full Name',
                                        hintText: 'Enter your full name',
                                        controller: _nameController,
                                        focusNode: _nameFocus,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        textInputAction: TextInputAction.next,
                                        fieldHeight: 48,
                                        enabled: !_isSubmitting,
                                        errorText: _nameError,
                                        onChanged: (_) {
                                          if (_hasAttemptedSubmit ||
                                              _nameError != null) {
                                            _validateFields();
                                          }
                                        },
                                        onSubmitted: (_) =>
                                            _emailFocus.requestFocus(),
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // Email
                                    StaggeredFadeSlide(
                                      animation: _emailReveal,
                                      slideOffsetY: 18,
                                      child: SlateTextField(
                                        label: 'Email',
                                        hintText: 'Enter your email',
                                        controller: _emailController,
                                        focusNode: _emailFocus,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        fieldHeight: 48,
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
                                    const SizedBox(height: 12),

                                    // Password
                                    StaggeredFadeSlide(
                                      animation: _passwordReveal,
                                      slideOffsetY: 18,
                                      child: SlateTextField(
                                        label: 'Password',
                                        hintText: '••••••••',
                                        controller: _passwordController,
                                        focusNode: _passwordFocus,
                                        isPassword: true,
                                        textInputAction: TextInputAction.next,
                                        fieldHeight: 48,
                                        enabled: !_isSubmitting,
                                        errorText: _passwordError,
                                        onChanged: (_) {
                                          if (_hasAttemptedSubmit ||
                                              _passwordError != null) {
                                            _validateFields();
                                          }
                                        },
                                        onSubmitted: (_) =>
                                            _confirmPasswordFocus
                                                .requestFocus(),
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // Confirm Password
                                    StaggeredFadeSlide(
                                      animation: _confirmReveal,
                                      slideOffsetY: 18,
                                      child: SlateTextField(
                                        label: 'Confirm Password',
                                        hintText: '••••••••',
                                        controller: _confirmPasswordController,
                                        focusNode: _confirmPasswordFocus,
                                        isPassword: true,
                                        textInputAction: TextInputAction.done,
                                        fieldHeight: 48,
                                        enabled: !_isSubmitting,
                                        errorText: _confirmError,
                                        onChanged: (_) {
                                          if (_hasAttemptedSubmit ||
                                              _confirmError != null) {
                                            _validateFields();
                                          }
                                        },
                                        onSubmitted: (_) => _handleRegister(),
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    // Morphing Royal Indigo pill Sign up button
                                    StaggeredFadeSlide(
                                      animation: _buttonReveal,
                                      slideOffsetY: 16,
                                      child: MorphingAuthButton(
                                        label: 'Sign up',
                                        isLoading: _isSubmitting,
                                        onPressed: _handleRegister,
                                      ),
                                    ),
                                    const SizedBox(height: 16),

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
                                    const SizedBox(height: 14),

                                    // Sequentially popping Facebook, Google, Apple circles
                                    SocialAuthRow(
                                      facebookAnimation: _facebookReveal,
                                      googleAnimation: _googleReveal,
                                      appleAnimation: _appleReveal,
                                      enabled:
                                          !_isSubmitting && !_isTransitioning,
                                      onProviderTap: _handleSocialSignUp,
                                    ),
                                    const SizedBox(height: 18),
                                  ],
                                ),

                                // Bottom "Already have an account? Log in"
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
                                          onTap: _navigateToLogin,
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 6,
                                            ),
                                            child: Text.rich(
                                              TextSpan(
                                                text:
                                                    'Already have an account? ',
                                                style: TextStyle(
                                                  color: LedgerColors.mutedText,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: 'Log in',
                                                    style: TextStyle(
                                                      color: LedgerColors
                                                          .primaryAction,
                                                      fontWeight:
                                                          FontWeight.w700,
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

                  return CurvedHeaderCurtain(
                    curtainDrop: curtainDrop,
                    headerScale: _headerScale,
                  );
                },
              ),

              // 3. Budget Mate On-Dark "M" logo + subtitle inside the curve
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
                          fontSize: 20,
                          letterSpacing: -0.2,
                          color: Colors.white,
                          markSize: 28,
                          markVariant: BrandMarkVariant.onDark,
                        ),
                        SizedBox(height: 7),
                        Text(
                          AppBrand.registerSubtitle,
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
      ),
    );
  }
}
