import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralized brand copy for Budget Mate.
class AppBrand {
  AppBrand._();

  static const String name = 'Budget Mate';
  static const String displayName = 'Budget Mate';
  static const String uppercaseName = 'BUDGET MATE';
  static const String splashTagline = 'Every rupee has a purpose.';
  static const String authHeroTitle = 'Every rupee has a purpose.';
  static const String authHeroSubtitle =
      "See what's in your accounts, what you've set aside and what you can spend today.";
  static const String loginSubtitle = 'Welcome back! Sign in to continue';
  static const String registerSubtitle = 'Create your account to get started';
}

/// Exact Royal Indigo Blue + Cool Slate Web/Companion colour tokens sampled 1:1
/// from `Budget Mate / Identity` and the `Web/` product design screens.
class LedgerColors {
  LedgerColors._();

  /// Deep navy ink for headings, labels, and primary figures (`#0F172A`).
  static const Color text = Color(0xFF0F172A);

  /// Brand Royal Indigo Blue for logo, primary buttons, links (`#3E52DC`).
  static const Color primaryAction = Color(0xFF3E52DC);

  /// Darker indigo pressed state (`#2F41BF`).
  static const Color primaryDark = Color(0xFF2F41BF);

  /// Warm golden-amber envelope flap triangle inside the Standard "M" mark (`#F2B45A`).
  static const Color brandAmber = Color(0xFFF2B45A);

  /// Soft lavender-indigo wash for Companion banners & active nav pills (`#EEF1FE`).
  static const Color guidance = Color(0xFFEEF1FE);

  /// Soft lavender border for guidance banners (`#D8E0FC`).
  static const Color guidanceBorder = Color(0xFFD8E0FC);

  /// Crisp cool off-white page canvas (`#F8FAFC`).
  static const Color page = Color(0xFFF8FAFC);

  /// Pure white elevated cards & inputs (`#FFFFFF`).
  static const Color field = Color(0xFFFFFFFF);

  /// Slate secondary text for subtitles, dates, descriptions (`#475569`).
  static const Color secondaryText = Color(0xFF475569);

  /// Muted slate caption text (`#64748B`).
  static const Color mutedText = Color(0xFF64748B);

  /// Subtle cool hairline card border & row divider (`#E2E8F0`).
  static const Color divider = Color(0xFFE2E8F0);

  /// Clean input field border (`#CBD5E1`).
  static const Color inputBorder = Color(0xFFCBD5E1);

  /// Positive income emerald green (`#059669`) from `Web/Overview.png`.
  static const Color incomeGreen = Color(0xFF059669);

  /// Shortfall & expense bar crimson (`#B91C1C`) from `Web/Spending Check.png` & `Web/Monthly review.png`.
  static const Color shortfall = Color(0xFFB91C1C);

  /// Family support emerald teal (`#0D9488`) from `Web/Overview.png`.
  static const Color family = Color(0xFF0D9488);

  /// Emergency fund warm amber (`#F59E0B`) from `Web/Overview.png`.
  static const Color reserve = Color(0xFFF59E0B);

  /// Savings sky indigo (`#3B82F6`).
  static const Color savings = Color(0xFF3B82F6);

  /// Soft rose caution / shortfall surface (`#FEF2F2`).
  static const Color cautionSurface = Color(0xFFFEF2F2);

  /// Soft rose border for caution / shortfall alerts (`#FECACA`).
  static const Color cautionBorder = Color(0xFFFECACA);

  /// Deep midnight navy for dark header & chart cards (`#0F172A`).
  static const Color darkSurface = Color(0xFF0F172A);
}

/// Clean modern geometric sans-serif typography matching the `Web/` screens.
class LedgerTypography {
  LedgerTypography._();

  /// Display & section heading style (crisp modern bold sans-serif).
  static TextStyle serif({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    Color color = LedgerColors.text,
    double? height,
    double letterSpacing = -0.45,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// Tabular financial figures for razor-aligned currency columns.
  static TextStyle figure({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color color = LedgerColors.text,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Subtle date/currency metadata line (`December 2026 · PKR`).
  static TextStyle periodMeta({Color color = LedgerColors.mutedText}) {
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: color,
    );
  }
}

/// Backwards-compatible colour aliases mapped to Royal Indigo Web tokens.
class AppColors {
  AppColors._();

  static const Color black = LedgerColors.primaryAction;
  static const Color darkInk = LedgerColors.text;
  static const Color surface = LedgerColors.page;
  static const Color white = LedgerColors.field;
  static const Color cobaltAccent = LedgerColors.primaryAction;

  static const Color textPrimary = LedgerColors.text;
  static const Color textSecondary = LedgerColors.secondaryText;
  static const Color textMuted = LedgerColors.mutedText;
  static const Color headerSubtitle = Color(0xFF94A3B8);
  static const Color hintText = Color(0xFF94A3B8);
  static const Color iconMuted = LedgerColors.mutedText;

  static const Color focusedBorder = LedgerColors.primaryAction;
  static const Color subtleDivider = LedgerColors.divider;
  static const Color error = LedgerColors.shortfall;
}

/// Application ThemeData and system chrome presets for Budget Mate Web Blue.
class AppTheme {
  AppTheme._();

  static const SystemUiOverlayStyle darkHeaderOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: LedgerColors.page,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static const SystemUiOverlayStyle pureBlackOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: LedgerColors.primaryAction,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static const SystemUiOverlayStyle lightScreenOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: LedgerColors.field,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: LedgerColors.page,
      primaryColor: LedgerColors.primaryAction,
      dividerColor: LedgerColors.divider,
      colorScheme: const ColorScheme.light(
        primary: LedgerColors.primaryAction,
        secondary: LedgerColors.family,
        surface: LedgerColors.page,
        onPrimary: LedgerColors.field,
        onSecondary: LedgerColors.field,
        onSurface: LedgerColors.text,
        error: LedgerColors.shortfall,
        onError: LedgerColors.field,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: LedgerColors.primaryAction,
        selectionColor: Color(0x333E52DC),
        selectionHandleColor: LedgerColors.primaryAction,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: LedgerColors.field,
        foregroundColor: LedgerColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: LedgerColors.divider,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LedgerColors.primaryAction,
          foregroundColor: LedgerColors.field,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LedgerColors.primaryAction,
          side: const BorderSide(color: LedgerColors.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
