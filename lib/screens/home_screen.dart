import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/budget_models.dart';
import '../services/auth_service.dart';
import '../services/budget_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/account_settings_drawer.dart';
import '../widgets/auth_transitions.dart';
import '../widgets/budget_action_sheets.dart';
import '../widgets/directional_entrance.dart';
import '../widgets/rolling_balance_text.dart';
import '../widgets/slate_logo.dart';
import '../widgets/transaction_row_tile.dart';
import 'login_screen.dart';
import 'tabs/accounts_tab.dart';
import 'tabs/activity_tab.dart';
import 'tabs/envelopes_tab.dart';
import 'tabs/forecasts_tab.dart';

/// Budget Mate Brand System token aliases.
class BudgetMateBrand {
  static const Color graphite = LedgerColors.text;
  static const Color cobaltBlue = LedgerColors.primaryAction;
  static const Color cobaltDark = LedgerColors.primaryDark;
  static const Color cobaltLight = LedgerColors.guidance;
  static const Color porcelain = LedgerColors.page;
  static const Color white = LedgerColors.field;

  static const Color personalNeeds = LedgerColors.primaryAction;
  static const Color familySupport = LedgerColors.family;
  static const Color savings = LedgerColors.savings;
  static const Color emergencyFund = LedgerColors.reserve;

  static const Color border = LedgerColors.divider;
  static const Color borderSubtle = LedgerColors.divider;
  static const Color textPrimary = LedgerColors.text;
  static const Color textSecondary = LedgerColors.secondaryText;
  static const Color textMuted = LedgerColors.mutedText;

  static const Color successGreen = LedgerColors.incomeGreen;
  static const Color successLight = Color(0xFFECFDF5);
  static const Color warningAmber = LedgerColors.reserve;
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color dangerRed = LedgerColors.shortfall;
  static const Color dangerLight = LedgerColors.cautionSurface;
}

/// Main Budget Mate application shell hosting all 5 core tabs:
/// 0. Overview (Royal Indigo Hero Balance Card, Quick Actions, Companion Banner,
///    Envelopes, Accounts, 7-day Forecast preview, Flagship Recent Activity)
/// 1. Accounts (Account balances, Transfer money, Add an account)
/// 2. Envelopes (Balances, Allocation Rules, Protected Family Support Ledger)
/// 3. History (Searchable chronological fintech transaction ledger)
/// 4. Review (Monthly Cash-Flow Review + 7/14-day Cash-Flow Forecasts)
/// + Header "Check" Spending Check pill & Profile Settings sidebar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _overviewScrollController = ScrollController();

  int _activeNavIndex = 0;
  int _envelopesInitialSegment = 0;
  int _envelopesTabKeySeed = 0;

  static const int _choreographyDurationMs = 1950;

  late final AnimationController _homeMotionController;
  CurvedAnimation? _choreographyAnim;
  Duration _balanceInitialDelay = const Duration(milliseconds: 260);
  int _balanceReplayToken = 0;
  bool _hasStartedEntrance = false;
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    BudgetController.instance.initialize();

    _homeMotionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _choreographyDurationMs + 80),
    );
    _choreographyAnim = CurvedAnimation(
      parent: _homeMotionController,
      curve: const Interval(0.03, 1.0, curve: Curves.linear),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
      final drawerOpen = _scaffoldKey.currentState?.isEndDrawerOpen ?? false;
      if (mounted && _activeNavIndex == 0 && isTopRoute && !drawerOpen) {
        _triggerHomeChoreography(incrementToken: true, leadInMs: 80);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasStartedEntrance) {
      _hasStartedEntrance = true;
      final routeAnim = ModalRoute.of(context)?.animation;
      final arrivingFromTransition =
          routeAnim != null && !routeAnim.isCompleted;
      _triggerHomeChoreography(
        incrementToken: false,
        leadInMs: arrivingFromTransition ? 240 : 60,
      );
    }
  }

  void _triggerHomeChoreography({
    required bool incrementToken,
    required int leadInMs,
  }) {
    final totalMs = leadInMs + _choreographyDurationMs;
    final leadInFrac = (leadInMs / totalMs).clamp(0.0, 0.35);

    _homeMotionController.duration = Duration(milliseconds: totalMs);
    _homeMotionController.value = 0.0;

    _choreographyAnim?.dispose();
    _choreographyAnim = CurvedAnimation(
      parent: _homeMotionController,
      curve: Interval(leadInFrac, 1.0, curve: Curves.linear),
    );

    final nextDelay = Duration(milliseconds: leadInMs + 220);
    if (incrementToken) {
      setState(() {
        _balanceInitialDelay = nextDelay;
        _balanceReplayToken++;
      });
    } else {
      _balanceInitialDelay = nextDelay;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _homeMotionController.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _overviewScrollController.dispose();
    _choreographyAnim?.dispose();
    _homeMotionController.dispose();
    super.dispose();
  }

  void _scrollOverviewToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_overviewScrollController.hasClients &&
          _overviewScrollController.offset > 0) {
        _overviewScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _openAccountSettingsSidebar() {
    HapticFeedback.lightImpact();
    _scaffoldKey.currentState?.openEndDrawer();
  }

  void _switchToTab(
    int tabIndex, {
    int envelopesSegment = 0,
    bool scrollToTop = false,
  }) {
    HapticFeedback.selectionClick();
    final target = tabIndex.clamp(0, 4);
    final reselectedOverview = target == 0 && _activeNavIndex == 0;

    setState(() {
      _activeNavIndex = target;
      if (target == 2) {
        _envelopesInitialSegment = envelopesSegment;
        _envelopesTabKeySeed++;
      }
    });

    if (target == 0 && (scrollToTop || reselectedOverview)) {
      _scrollOverviewToTop();
    }
  }

  void _handleSignOut() {
    HapticFeedback.lightImpact();
    AuthService.instance.signOut();
    SystemChrome.setSystemUIOverlayStyle(AppTheme.darkHeaderOverlay);
    Navigator.of(context).pushReplacement(
      InstantBlackRoute<void>(page: const LoginScreen()),
    );
  }

  void _openSmartAlertsSheet(CashFlowForecastSummary forecast) {
    HapticFeedback.selectionClick();
    final controller = BudgetController.instance;
    final atRisk = forecast.atRiskEnvelopes;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: LedgerColors.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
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
                const SizedBox(height: 16),
                Text(
                  'Budget Alerts',
                  style: LedgerTypography.serif(fontSize: 22),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Live envelope health & 14-day cash-flow diagnostics',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: LedgerColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                if (controller.unallocatedPool > 0) ...[
                  _AlertItemTile(
                    icon: Icons.auto_awesome_rounded,
                    color: LedgerColors.primaryAction,
                    bg: LedgerColors.guidance,
                    title: 'Some money is still unallocated',
                    body:
                        '${formatCurrency(controller.unallocatedPool, currency: controller.currency)} is ready to assign to envelopes.',
                  ),
                  const SizedBox(height: 10),
                ],
                if (atRisk.isEmpty)
                  _AlertItemTile(
                    icon: Icons.verified_rounded,
                    color: LedgerColors.incomeGreen,
                    bg: const Color(0xFFECFDF5),
                    title: 'All ${controller.envelopes.length} Envelopes Healthy',
                    body:
                        'No projected shortfalls over the next 14 days at your current spending rate.',
                  )
                else
                  for (final ef in atRisk) ...[
                    _AlertItemTile(
                      icon: ef.hasShortfallRisk
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline_rounded,
                      color: ef.hasShortfallRisk
                          ? LedgerColors.shortfall
                          : const Color(0xFFB45309),
                      bg: LedgerColors.cautionSurface,
                      title: ef.hasShortfallRisk
                          ? '${ef.envelope.name}: Shortfall on Day ${ef.shortfallDay}'
                          : '${ef.envelope.name}: Tight Buffer',
                      body:
                          'Current balance ${formatCurrency(ef.envelope.currentBalance, currency: controller.currency)} at ${formatCurrency(ef.dailyBurnRate, currency: controller.currency)}/day burn.',
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _switchToTab(4);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LedgerColors.primaryAction,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Open Monthly Review & Forecast',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: BudgetController.instance,
      builder: (context, _) {
        final controller = BudgetController.instance;
        final activeUser = AuthService.instance.activeUser;
        final forecast14 = controller.computeForecast(horizonDays: 14);
        final hasAlertDot =
            forecast14.atRiskEnvelopes.isNotEmpty ||
            controller.unallocatedPool > 0;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.lightScreenOverlay,
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: LedgerColors.page,
            drawerScrimColor: LedgerColors.text.withValues(alpha: 0.42),
            endDrawerEnableOpenDragGesture: true,
            endDrawer: AccountSettingsDrawer(
              activeEnvelopeCount: controller.envelopes.length,
              totalBalance: controller.totalTrackedFunds,
              hideBalances: controller.hideBalances,
              onHideBalancesChanged: controller.setHideBalances,
              onProfileUpdated: () => setState(() {}),
              onLogoutConfirmed: _handleSignOut,
            ),
            appBar: AppBar(
              backgroundColor: LedgerColors.field,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              titleSpacing: 18,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: LedgerColors.divider),
              ),
              title: const BudgetMateLogo(
                fontSize: 18.5,
                markSize: 28,
                color: LedgerColors.primaryAction,
              ),
              actions: [
                // Quick Spending Check pill
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: TextButton(
                    onPressed: () => showSpendingCheckSheet(context),
                    style: TextButton.styleFrom(
                      backgroundColor: LedgerColors.guidance,
                      foregroundColor: LedgerColors.primaryAction,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 0,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    child: const Text(
                      'Check',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        size: 21,
                      ),
                      color: LedgerColors.secondaryText,
                      tooltip: 'Alerts',
                      onPressed: () => _openSmartAlertsSheet(forecast14),
                    ),
                    if (hasAlertDot)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          width: 7.5,
                          height: 7.5,
                          decoration: BoxDecoration(
                            color: forecast14.hasAnyShortfall
                                ? LedgerColors.shortfall
                                : LedgerColors.primaryAction,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: LedgerColors.field,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Tooltip(
                  message: 'Account Settings',
                  child: Semantics(
                    button: true,
                    label: 'Account Settings',
                    child: GestureDetector(
                      onTap: _openAccountSettingsSidebar,
                      child: Container(
                        margin: const EdgeInsets.only(right: 16, left: 2),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: LedgerColors.guidance,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LedgerColors.primaryAction
                                .withValues(alpha: 0.22),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            activeUser.initials,
                            style: const TextStyle(
                              color: LedgerColors.primaryAction,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: IndexedStack(
                index: _activeNavIndex.clamp(0, 4),
                children: [
                  _buildOverviewTab(controller),
                  const AccountsTab(),
                  EnvelopesTab(
                    key: ValueKey('env_tab_$_envelopesTabKeySeed'),
                    initialSegment: _envelopesInitialSegment,
                  ),
                  const ActivityTab(),
                  ForecastsTab(
                    // Fixes Video 2 bug: jumps to Overview AND scrolls smoothly to Balance Hero!
                    onCheckBalances: () => _switchToTab(0, scrollToTop: true),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: _buildBottomNavigationBar(),
          ),
        );
      },
    );
  }

  /// Tab 0: Flagship Market-Ready Budget Mate Overview.
  Widget _buildOverviewTab(BudgetController controller) {
    final currency = controller.currency;
    final hidden = controller.hideBalances;
    final totalFunds = controller.totalTrackedFunds;
    final inEnvelopes = controller.totalInEnvelopes;
    final unallocated = controller.unallocatedPool;
    final allocatedRatio =
        totalFunds > 0 ? (inEnvelopes / totalFunds).clamp(0.0, 1.0) : 0.0;
    final forecast7 = controller.computeForecast(horizonDays: 7);
    final firstName = AuthService.instance.activeUser.firstName;

    return SingleChildScrollView(
      controller: _overviewScrollController,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Flagship Royal Indigo Balance Hero Card
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.00,
            endInterval: 0.30,
            offsetFrom: const Offset(0, 18),
            scaleFrom: 0.96,
            child: _buildHeroBalanceCard(
              controller: controller,
              firstName: firstName,
              totalFunds: totalFunds,
              inEnvelopes: inEnvelopes,
              unallocated: unallocated,
              allocatedRatio: allocatedRatio,
              currency: currency,
              hidden: hidden,
            ),
          ),
          const SizedBox(height: 14),

          // 2. Primary + Quick Action Row (clean 4-tile fintech grid)
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.10,
            endInterval: 0.38,
            offsetFrom: const Offset(0, 18),
            child: _buildQuickActionsStrip(),
          ),
          const SizedBox(height: 14),

          // 3. Companion Guidance Banner
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.20,
            endInterval: 0.48,
            offsetFrom: const Offset(0, 16),
            child: unallocated > 0
                ? LedgerGuidanceBanner(
                    title: 'Some money is still unallocated.',
                    body:
                        'Set it aside for a purpose without moving cash between accounts.',
                    actionLabel: 'Assign funds →',
                    expression: CompanionExpression.guidance,
                    onActionTap: () => showConfirmSplitPoolSheet(context),
                  )
                : LedgerGuidanceBanner(
                    title: 'Every rupee has a purpose.',
                    body:
                        'All tracked funds are assigned to envelopes. Check before spending anytime.',
                    actionLabel: 'Check spending →',
                    expression: CompanionExpression.confirmed,
                    onActionTap: () => showSpendingCheckSheet(context),
                  ),
          ),
          const SizedBox(height: 16),

          // 4. Envelopes Card with Icon Badges & Mini Progress Bars
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.32,
            endInterval: 0.62,
            offsetFrom: const Offset(0, 18),
            child: _buildEnvelopesCard(controller, currency, hidden),
          ),
          const SizedBox(height: 16),

          // 5. Accounts Card with Bank/Wallet Icon Badges
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.44,
            endInterval: 0.74,
            offsetFrom: const Offset(0, 18),
            child: _buildAccountsCard(controller, currency, hidden),
          ),
          const SizedBox(height: 16),

          // 6. 7-Day Cash-Flow Outlook Card
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.54,
            endInterval: 0.84,
            offsetFrom: const Offset(0, 18),
            child: _buildOutlookPreviewCard(controller, forecast7),
          ),
          const SizedBox(height: 16),

          // 7. Flagship 2-Line Recent Activity Card (completely redesigned!)
          DirectionalEntrance(
            animation: _choreographyAnim!,
            beginInterval: 0.64,
            endInterval: 0.96,
            offsetFrom: const Offset(0, 18),
            child: _buildRecentActivitySection(controller),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBalanceCard({
    required BudgetController controller,
    required String firstName,
    required double totalFunds,
    required double inEnvelopes,
    required double unallocated,
    required double allocatedRatio,
    required String currency,
    required bool hidden,
  }) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3E52DC), Color(0xFF2838B0)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: LedgerColors.primaryAction.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle soft radial highlight in top-right corner
          Positioned(
            right: -36,
            top: -36,
            child: IgnorePointer(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top meta row: Period pill + Privacy toggle
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            formatLedgerPeriod(currency),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.setHideBalances(!hidden);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              hidden
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              hidden ? 'Show' : 'Hide',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Text(
                  'Across all accounts · Hi, $firstName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFD8E0FC),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),

                // Mechanical rolling odometer balance
                RollingBalanceText(
                  amount: totalFunds,
                  currency: currency,
                  hidden: hidden,
                  replayToken: _balanceReplayToken,
                  initialDelay: _balanceInitialDelay,
                  rollDuration: const Duration(milliseconds: 2350),
                  style: LedgerTypography.figure(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 14),

                // Multi-segment Money by Purpose Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 7,
                    color: Colors.white.withValues(alpha: 0.16),
                    child: totalFunds > 0
                        ? Row(
                            children: [
                              for (final env in controller.envelopes)
                                if (env.currentBalance > 0)
                                  Expanded(
                                    flex: env.currentBalance
                                        .round()
                                        .clamp(1, 100000000),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 1.5),
                                      color: env.accentColor ==
                                              LedgerColors.primaryAction
                                          ? const Color(0xFF93C5FD)
                                          : env.accentColor,
                                    ),
                                  ),
                              if (unallocated > 0)
                                Expanded(
                                  flex: unallocated.round().clamp(1, 100000000),
                                  child: Container(
                                    color: Colors.white.withValues(alpha: 0.40),
                                  ),
                                ),
                            ],
                          )
                        : FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: allocatedRatio,
                            child: Container(color: Colors.white),
                          ),
                  ),
                ),
                const SizedBox(height: 14),

                // Two frosted sub-stat tiles: In envelopes | Unallocated
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'In envelopes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFFD8E0FC),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatCurrency(
                                inEnvelopes,
                                currency: currency,
                                hidden: hidden,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LedgerTypography.figure(
                                fontSize: 13.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: unallocated > 0
                            ? () => showConfirmSplitPoolSheet(context)
                            : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Flexible(
                                    child: Text(
                                      'Unallocated',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFFD8E0FC),
                                      ),
                                    ),
                                  ),
                                  if (unallocated > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: LedgerColors.brandAmber,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: const Text(
                                        'Assign',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1E1B4B),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatCurrency(
                                  unallocated,
                                  currency: currency,
                                  hidden: hidden,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LedgerTypography.figure(
                                  fontSize: 13.5,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsStrip() {
    return Column(
      children: [
        // Primary pair: Record income & Record expense
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                label: 'Record income',
                icon: Icons.south_west_rounded,
                iconBg: const Color(0xFFECFDF5),
                iconColor: LedgerColors.incomeGreen,
                onTap: () => showAddIncomeSheet(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionCard(
                label: 'Record expense',
                icon: Icons.north_east_rounded,
                iconBg: LedgerColors.guidance,
                iconColor: LedgerColors.primaryAction,
                isPrimary: true,
                onTap: () => showAddExpenseSheet(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Secondary tools: Scan Receipt (OCR) & Spending Check
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                label: 'Scan Receipt',
                icon: Icons.document_scanner_outlined,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: LedgerColors.savings,
                compact: true,
                onTap: () => showScanReceiptSheet(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionCard(
                label: 'Spending Check',
                icon: Icons.verified_outlined,
                iconBg: LedgerColors.guidance,
                iconColor: LedgerColors.primaryAction,
                compact: true,
                onTap: () => showSpendingCheckSheet(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEnvelopesCard(
    BudgetController controller,
    String currency,
    bool hidden,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: LedgerColors.field,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LedgerColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Envelopes',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LedgerTypography.serif(fontSize: 18),
                ),
              ),
              GestureDetector(
                onTap: () => showCreateOrEditEnvelopeSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: LedgerColors.guidance,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '+ New',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: LedgerColors.primaryAction,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => _switchToTab(2, envelopesSegment: 1),
                child: const Text(
                  'Rules →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: LedgerColors.primaryAction,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: LedgerColors.divider),
          for (final env in controller.envelopes) ...[
            InkWell(
              onTap: () => _switchToTab(
                2,
                envelopesSegment: env.id == 'env_family' ? 2 : 0,
              ),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: env.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        env.icon,
                        size: 18,
                        color: env.accentColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  env.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: LedgerColors.text,
                                  ),
                                ),
                              ),
                              if (env.isProtected) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.shield_outlined,
                                  size: 13,
                                  color: env.accentColor,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: env.percentageRemaining,
                              minHeight: 4.5,
                              backgroundColor: LedgerColors.page,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                env.isOverdrawn
                                    ? LedgerColors.shortfall
                                    : env.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatCurrency(
                            env.currentBalance,
                            currency: currency,
                            hidden: hidden,
                          ),
                          style: LedgerTypography.figure(
                            fontSize: 13.5,
                            color: env.isOverdrawn
                                ? LedgerColors.shortfall
                                : LedgerColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${env.allocationPercent.round()}% split',
                          style: const TextStyle(
                            fontSize: 11,
                            color: LedgerColors.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (env != controller.envelopes.last)
              const Divider(color: LedgerColors.divider),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountsCard(
    BudgetController controller,
    String currency,
    bool hidden,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: LedgerColors.field,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LedgerColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Accounts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LedgerTypography.serif(fontSize: 18),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _switchToTab(1),
                child: const Text(
                  'Manage →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: LedgerColors.primaryAction,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: LedgerColors.divider),
          for (final acc in controller.accounts) ...[
            InkWell(
              onTap: () => _switchToTab(1),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: acc.name.toLowerCase().contains('bank')
                            ? LedgerColors.guidance
                            : const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        acc.name.toLowerCase().contains('bank')
                            ? Icons.account_balance_rounded
                            : Icons.account_balance_wallet_rounded,
                        size: 18,
                        color: acc.name.toLowerCase().contains('bank')
                            ? LedgerColors.primaryAction
                            : LedgerColors.family,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            acc.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              color: LedgerColors.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            'Available cash balance',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: LedgerColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      formatCurrency(
                        acc.balance,
                        currency: currency,
                        hidden: hidden,
                      ),
                      style: LedgerTypography.figure(
                        fontSize: 14,
                        color: acc.isOverdrawn
                            ? LedgerColors.shortfall
                            : LedgerColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (acc != controller.accounts.last)
              const Divider(color: LedgerColors.divider),
          ],
        ],
      ),
    );
  }

  Widget _buildOutlookPreviewCard(
    BudgetController controller,
    CashFlowForecastSummary forecast7,
  ) {
    final hidden = controller.hideBalances;
    final currency = controller.currency;
    final days = forecast7.totalPoints.take(7).toList();

    return Material(
      color: LedgerColors.field,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _switchToTab(4),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LedgerColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '7-Day Cash-Flow Outlook',
                      overflow: TextOverflow.ellipsis,
                      style: LedgerTypography.serif(fontSize: 17.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: forecast7.hasAnyShortfall
                          ? LedgerColors.cautionSurface
                          : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      forecast7.hasAnyShortfall ? 'Shortfall Risk' : 'Healthy',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: forecast7.hasAnyShortfall
                            ? LedgerColors.shortfall
                            : LedgerColors.incomeGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Burn: ${formatCurrency(forecast7.totalDailyBurnRate, currency: currency, hidden: hidden)}/day · Tap for Monthly Review',
                style: const TextStyle(
                  fontSize: 12,
                  color: LedgerColors.secondaryText,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final pt in days)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          children: [
                            Text(
                              pt.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: pt.dayIndex == 0
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: pt.dayIndex == 0
                                    ? LedgerColors.primaryAction
                                    : LedgerColors.secondaryText,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              height: 34,
                              decoration: BoxDecoration(
                                color: pt.projectedBalance < 0
                                    ? LedgerColors.cautionSurface
                                    : pt.dayIndex == 0
                                    ? LedgerColors.primaryAction
                                    : LedgerColors.page,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: pt.projectedBalance < 0
                                      ? LedgerColors.shortfall
                                      : pt.dayIndex == 0
                                      ? LedgerColors.primaryAction
                                      : LedgerColors.divider,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  formatCurrency(
                                    pt.projectedBalance,
                                    currency: currency,
                                    hidden: hidden,
                                    compact: true,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: pt.projectedBalance < 0
                                        ? LedgerColors.shortfall
                                        : pt.dayIndex == 0
                                        ? Colors.white
                                        : LedgerColors.text,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Redesigned Flagship 2-line Recent Activity Card with icon badges & zero truncation.
  Widget _buildRecentActivitySection(BudgetController controller) {
    final recent = controller.transactions.take(5).toList();
    final currency = controller.currency;
    final hidden = controller.hideBalances;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: LedgerColors.field,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LedgerColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent activity',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerTypography.serif(fontSize: 18),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Latest ${recent.length} recorded entries',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: LedgerColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _switchToTab(3),
                style: TextButton.styleFrom(
                  backgroundColor: LedgerColors.guidance,
                  foregroundColor: LedgerColors.primaryAction,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'View all →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: LedgerColors.divider),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No transactions recorded yet.',
                  style: TextStyle(
                    color: LedgerColors.secondaryText,
                    fontSize: 13.5,
                  ),
                ),
              ),
            )
          else
            for (final tx in recent) ...[
              FintechTransactionTile(
                tx: tx,
                currency: currency,
                hidden: hidden,
                onTap: () => showTransactionDetailSheet(context, tx),
              ),
              if (tx != recent.last)
                const Divider(color: LedgerColors.divider),
            ],
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    const items = [
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Overview',
      ),
      (
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
        label: 'Accounts',
      ),
      (
        icon: Icons.mail_outline_rounded,
        activeIcon: Icons.mail_rounded,
        label: 'Envelopes',
      ),
      (
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        label: 'History',
      ),
      (
        icon: Icons.insights_outlined,
        activeIcon: Icons.insights_rounded,
        label: 'Review',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: LedgerColors.field,
        border: Border(
          top: BorderSide(color: LedgerColors.divider, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _switchToTab(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _activeNavIndex == i
                                ? LedgerColors.guidance
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _activeNavIndex == i
                                ? items[i].activeIcon
                                : items[i].icon,
                            size: 20,
                            color: _activeNavIndex == i
                                ? LedgerColors.primaryAction
                                : LedgerColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: _activeNavIndex == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _activeNavIndex == i
                                ? LedgerColors.primaryAction
                                : LedgerColors.secondaryText,
                          ),
                        ),
                      ],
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

class _QuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;
  final bool isPrimary;
  final bool compact;

  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
    this.isPrimary = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? LedgerColors.primaryAction : LedgerColors.field,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: compact ? 10 : 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isPrimary
                ? null
                : Border.all(color: LedgerColors.divider),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: compact ? 26 : 30,
                height: compact ? 26 : 30,
                decoration: BoxDecoration(
                  color: isPrimary
                      ? Colors.white.withValues(alpha: 0.18)
                      : iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: compact ? 15 : 17,
                  color: isPrimary ? Colors.white : iconColor,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 12.5 : 13,
                    fontWeight: FontWeight.w700,
                    color: isPrimary ? Colors.white : LedgerColors.text,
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

class _AlertItemTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String body;

  const _AlertItemTile({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12,
                    color: LedgerColors.text,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
