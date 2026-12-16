import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:financial_app/main.dart';
import 'package:financial_app/models/budget_models.dart';
import 'package:financial_app/screens/home_screen.dart';
import 'package:financial_app/screens/login_screen.dart';
import 'package:financial_app/screens/register_screen.dart';
import 'package:financial_app/screens/splash_screen.dart';
import 'package:financial_app/services/auth_service.dart';
import 'package:financial_app/services/budget_controller.dart';
import 'package:financial_app/services/expense_categorizer.dart';
import 'package:financial_app/widgets/account_settings_drawer.dart';
import 'package:financial_app/widgets/directional_entrance.dart';
import 'package:financial_app/widgets/morphing_auth_button.dart';
import 'package:financial_app/widgets/rolling_balance_text.dart';
import 'package:financial_app/widgets/slate_logo.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService.instance.resetForTesting();
    BudgetController.instance.resetForTesting();
  });

  Future<void> settleAuthScreen(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  }

  // ==========================================================================
  // ENGINE UNIT TESTS (Accounts, Envelopes, Rules, Spending Check, Review)
  // ==========================================================================

  group('Core Ledger Financial Engines', () {
    test('Envelope Allocation Engine splits income & credits target account', () {
      final ctrl = BudgetController.instance;
      final beforePersonal = ctrl.envelopeById('env_personal').currentBalance;
      final beforeFamily = ctrl.envelopeById('env_family').currentBalance;
      final beforeSavings = ctrl.envelopeById('env_savings').currentBalance;
      final beforeEmergency = ctrl.envelopeById('env_emergency').currentBalance;
      final beforeBank = ctrl.accountById('acc_bank').balance;

      final split = ctrl.recordIncome(
        amount: 100000,
        sourceTitle: 'Freelance Milestone',
        autoSplit: true,
        accountId: 'acc_bank',
      );

      expect(split['env_personal'], 35000);
      expect(split['env_family'], 20000);
      expect(split['env_savings'], 30000);
      expect(split['env_emergency'], 15000);

      expect(
        ctrl.envelopeById('env_personal').currentBalance,
        beforePersonal + 35000,
      );
      expect(
        ctrl.envelopeById('env_family').currentBalance,
        beforeFamily + 20000,
      );
      expect(
        ctrl.envelopeById('env_savings').currentBalance,
        beforeSavings + 30000,
      );
      expect(
        ctrl.envelopeById('env_emergency').currentBalance,
        beforeEmergency + 15000,
      );
      expect(ctrl.accountById('acc_bank').balance, beforeBank + 100000);
      expect(ctrl.transactions.first.title, 'Freelance Milestone');
      expect(ctrl.transactions.first.source, TransactionSource.autoSplit);
    });

    test('Accounts, Account Transfers & Budget Moves preserve accounting identity', () {
      final ctrl = BudgetController.instance;
      final earnedBefore = ctrl.earnedIncomeThisMonth;
      final expensesBefore = ctrl.recordedExpensesThisMonth;
      final envTotalBefore = ctrl.totalInEnvelopes;
      final unallocBefore = ctrl.unallocatedPool;

      // 1. Add account with opening balance -> goes to Unallocated, stays out of earned income
      final acc = ctrl.addAccount(name: 'Mobile wallet', openingBalance: 10000);
      expect(ctrl.unallocatedPool, unallocBefore + 10000);
      expect(ctrl.earnedIncomeThisMonth, earnedBefore);
      expect(ctrl.totalAcrossAccounts, ctrl.totalTrackedFunds);

      // 2. Transfer between accounts -> envelopes & cash flow unchanged
      final bankBefore = ctrl.accountById('acc_bank').balance;
      final okTransfer = ctrl.transferBetweenAccounts(
        fromAccountId: 'acc_bank',
        toAccountId: acc.id,
        amount: 5000,
      );
      expect(okTransfer, isTrue);
      expect(ctrl.accountById('acc_bank').balance, bankBefore - 5000);
      expect(ctrl.accountById(acc.id).balance, 15000);
      expect(ctrl.totalInEnvelopes, envTotalBefore);
      expect(ctrl.earnedIncomeThisMonth, earnedBefore);
      expect(ctrl.recordedExpensesThisMonth, expensesBefore);

      // 3. Move budget from Unallocated to Savings -> physical accounts unchanged
      final savingsBefore = ctrl.envelopeById('env_savings').currentBalance;
      final okMove = ctrl.moveBudget(
        fromId: 'unallocated',
        toId: 'env_savings',
        amount: 8000,
      );
      expect(okMove, isTrue);
      expect(
        ctrl.envelopeById('env_savings').currentBalance,
        savingsBefore + 8000,
      );
      expect(ctrl.accountById(acc.id).balance, 15000);
      expect(ctrl.totalAcrossAccounts, ctrl.totalTrackedFunds);
    });

    test('Income Source Allocation Rules enforce <= 100% and support removal via 0%', () {
      final ctrl = BudgetController.instance;
      final src = ctrl.addIncomeSource('Consulting');
      expect(
        ctrl.updateIncomeSourceShare(
          sourceId: src.id,
          envelopeId: 'env_personal',
          percent: 60,
        ),
        isTrue,
      );
      expect(
        ctrl.updateIncomeSourceShare(
          sourceId: src.id,
          envelopeId: 'env_savings',
          percent: 50, // 60 + 50 = 110 -> rejected
        ),
        isFalse,
      );
      expect(
        ctrl.updateIncomeSourceShare(
          sourceId: src.id,
          envelopeId: 'env_savings',
          percent: 40, // 60 + 40 = 100 -> accepted
        ),
        isTrue,
      );
      expect(ctrl.sourceById(src.id).totalAssignedPercent, 100);

      // Remove share by entering 0
      expect(
        ctrl.updateIncomeSourceShare(
          sourceId: src.id,
          envelopeId: 'env_savings',
          percent: 0,
        ),
        isTrue,
      );
      expect(ctrl.sourceById(src.id).totalAssignedPercent, 60);
    });

    test('Spending Check evaluates BOTH payment account and envelope without moving money', () {
      final ctrl = BudgetController.instance;
      final walletBefore = ctrl.accountById('acc_wallet').balance; // 15,000
      final personalBefore =
          ctrl.envelopeById('env_personal').currentBalance; // 62,500

      // Paying 25,000 from Wallet (15,000) against Personal Needs (62,500):
      // Envelope has funds, but Account falls short by 10,000!
      final verdict = ctrl.evaluateSpendingCheck(
        envelopeId: 'env_personal',
        accountId: 'acc_wallet',
        amount: 25000,
      );

      expect(verdict.status, SpendingDecisionStatus.deficit);
      expect(verdict.isAccountShort, isTrue);
      expect(verdict.isEnvelopeShort, isFalse);
      expect(verdict.headline, 'Your account falls short');
      expect(verdict.accountRemainingAfterPurchase, -10000);
      expect(verdict.remainingAfterPurchase, personalBefore - 25000);

      // Balances must remain completely unchanged
      expect(ctrl.accountById('acc_wallet').balance, walletBefore);
      expect(ctrl.envelopeById('env_personal').currentBalance, personalBefore);
    });

    test('Rule-based ExpenseCategorizer matches Pakistani & common keywords', () {
      expect(
        ExpenseCategorizer.suggest('Metro Grocery Store')?.envelopeId,
        'env_personal',
      );
      expect(
        ExpenseCategorizer.suggest('Mom Monthly Remittance')?.envelopeId,
        'env_family',
      );
      expect(
        ExpenseCategorizer.suggest('LESCO Electricity Bill')?.envelopeId,
        'env_personal',
      );
      expect(
        ExpenseCategorizer.suggest('Emergency Hospital Clinic')?.envelopeId,
        'env_emergency',
      );
      expect(
        ExpenseCategorizer.suggest('Al Meezan Mutual Fund Savings')?.envelopeId,
        'env_savings',
      );
    });

    test('Dynamic Cash-Flow Forecast detects shortfall after high expenses', () {
      final ctrl = BudgetController.instance;
      ctrl.recordExpense(
        title: 'Heavy Travel & Gear',
        amount: 55000,
        envelopeId: 'env_personal',
      );

      final forecast14 = ctrl.computeForecast(horizonDays: 14);
      final personalForecast = forecast14.envelopeForecasts
          .firstWhere((f) => f.envelope.id == 'env_personal');

      expect(personalForecast.dailyBurnRate, greaterThan(0));
      expect(personalForecast.hasShortfallRisk, isTrue);
      expect(personalForecast.shortfallDay, isNotNull);
      expect(forecast14.hasAnyShortfall, isTrue);
    });

    test('Allocation rule update validates sum == 100% and transaction delete reverses envelope & account', () {
      final ctrl = BudgetController.instance;

      expect(
        ctrl.updateAllocationRules({
          'env_personal': 40,
          'env_family': 20,
          'env_savings': 20,
          'env_emergency': 10,
        }),
        isFalse,
      );

      expect(
        ctrl.updateAllocationRules({
          'env_personal': 40,
          'env_family': 25,
          'env_savings': 25,
          'env_emergency': 10,
        }),
        isTrue,
      );
      expect(ctrl.envelopeById('env_family').allocationPercent, 25);

      final beforeEnv = ctrl.envelopeById('env_family').currentBalance;
      final beforeAcc = ctrl.accountById('acc_bank').balance;
      final tx = ctrl.recordExpense(
        title: 'Parents Medicine',
        amount: 5000,
        envelopeId: 'env_family',
        accountId: 'acc_bank',
        recipient: 'Parents',
      );
      expect(ctrl.envelopeById('env_family').currentBalance, beforeEnv - 5000);
      expect(ctrl.accountById('acc_bank').balance, beforeAcc - 5000);

      ctrl.deleteTransaction(tx.id);
      expect(ctrl.envelopeById('env_family').currentBalance, beforeEnv);
      expect(ctrl.accountById('acc_bank').balance, beforeAcc);
    });
  });

  // ==========================================================================
  // AUTH & NAVIGATION FLOW TESTS
  // ==========================================================================

  testWidgets('Splash animates cleanly into LoginScreen with Royal Blue wave & branding',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BudgetMateApp());
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(BudgetMateMark), findsOneWidget);
    expect(find.text('Budget Mate'), findsOneWidget);
    expect(find.text('Every rupee has a purpose.'), findsOneWidget);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 2550));

    expect(find.byType(LoginScreen), findsOneWidget);
    await settleAuthScreen(tester);
    expect(find.text('Welcome back! Sign in to continue'), findsOneWidget);
  });

  testWidgets('Login morphs Royal Blue button, sweeps liquid curtain, and opens HomeScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await settleAuthScreen(tester);

    await tester.enterText(find.byType(TextField).first, 'hub.aftab@gmail.com');
    await tester.enterText(find.byType(TextField).last, '1234');

    final submitBtn = find.byType(MorphingAuthButton);
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Login sweeps liquid curtain into RegisterScreen ("Sign up")',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await settleAuthScreen(tester);

    final signUpLink = find.textContaining('Sign up');
    await tester.ensureVisible(signUpLink);
    await tester.tap(signUpLink);
    await tester.pump(const Duration(milliseconds: 480));
    await settleAuthScreen(tester);

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('Create your account to get started'), findsOneWidget);
  });

  // ==========================================================================
  // LIVE WORKING 5 TABS, MODALS & SIDEBAR TESTS
  // ==========================================================================

  testWidgets('All 5 Ledger bottom nav tabs render dynamic views with zero overflow',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    // Tab 0: Overview
    expect(find.textContaining('Across all accounts'), findsOneWidget);
    expect(find.text('Record income'), findsOneWidget);
    expect(find.text('Record expense'), findsOneWidget);

    // Tab 1: Accounts
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    expect(find.text('Account balances'), findsOneWidget);
    expect(find.text('Add an account'), findsOneWidget);

    // Tab 2: Envelopes (Balances -> Allocation Rules -> Family Support)
    await tester.tap(find.text('Envelopes').last);
    await tester.pumpAndSettle();
    expect(find.text('Envelope balances'), findsOneWidget);

    await tester.tap(find.text('Allocation Rules'));
    await tester.pumpAndSettle();
    expect(find.text('Income sources'), findsOneWidget);

    await tester.tap(find.text('Family Support').first);
    await tester.pumpAndSettle();
    expect(find.text('PROTECTED FAMILY LEDGER'), findsOneWidget);

    // Tab 3: History
    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.text('OCR Receipts'), findsOneWidget);
    expect(find.text('Inflow'), findsOneWidget);
    expect(find.text('Outflow'), findsOneWidget);

    // Tab 4: Review (Monthly cash flow + 7/14-day Forecast)
    await tester.tap(find.text('Review').last);
    await tester.pumpAndSettle();
    expect(find.text('Cash flow this month'), findsOneWidget);
    expect(find.text('Earned income'), findsOneWidget);
    final outlook14 = find.text('14-Day Outlook');
    await tester.scrollUntilVisible(
      outlook14,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(outlook14);
    await tester.pumpAndSettle();
    expect(find.text('PROJECTED DAY-14 TOTAL'), findsOneWidget);
  });

  testWidgets('Record income sheet previews split and updates total tracked funds',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    final initialTotal = BudgetController.instance.totalInEnvelopes;

    await tester.tap(find.text('Record income'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '100000');
    await tester.pumpAndSettle();
    expect(find.text('Where it goes'), findsOneWidget);

    final submit = find.widgetWithText(ElevatedButton, 'Record income');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      BudgetController.instance.totalInEnvelopes,
      initialTotal + 100000,
    );
  });

  testWidgets('Record expense auto-categorizes by keyword and deducts live',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    final beforeFamily =
        BudgetController.instance.envelopeById('env_family').currentBalance;

    await tester.tap(find.text('Record expense'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '8000');
    await tester.enterText(fields.at(1), 'Mom Monthly Support');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Auto-categorized: Family Support'),
      findsOneWidget,
    );

    final recordBtn =
        find.widgetWithText(ElevatedButton, 'Record expense').last;
    await tester.ensureVisible(recordBtn);
    await tester.tap(recordBtn);
    await tester.pumpAndSettle();

    expect(
      BudgetController.instance.envelopeById('env_family').currentBalance,
      beforeFamily - 8000,
    );
  });

  testWidgets('Spending Check sheet evaluates proposed expense and displays verdict',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spending Check').first);
    await tester.pumpAndSettle();
    expect(find.text('No money moves when you check.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '2500');
    await tester.pumpAndSettle();

    final checkBtn = find.widgetWithText(ElevatedButton, 'Check spending');
    await tester.ensureVisible(checkBtn);
    await tester.tap(checkBtn);
    await tester.pumpAndSettle();

    expect(find.text('What this means'), findsOneWidget);
  });

  testWidgets('Scan Receipt sample flow extracts fields and deducts on confirm',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    final beforePersonal =
        BudgetController.instance.envelopeById('env_personal').currentBalance;

    await tester.tap(find.text('Scan Receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);

    await tester.tap(find.textContaining('Metro Grocery'));
    await tester.pump(const Duration(milliseconds: 850));
    await tester.pumpAndSettle();

    final confirmBtn = find.text('Confirm & Deduct from Envelope');
    await tester.ensureVisible(confirmBtn);
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    expect(
      BudgetController.instance.envelopeById('env_personal').currentBalance,
      beforePersonal - 4850,
    );
    expect(
      BudgetController.instance.transactions.first.source,
      TransactionSource.ocrReceipt,
    );
  });

  testWidgets(
      'Account Settings sidebar toggles Hide Balances and confirms Logout',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Account Settings'));
    await tester.pumpAndSettle();

    expect(find.text('ACCOUNT SETTINGS'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);

    await tester.drag(
      find.descendant(
        of: find.byType(AccountSettingsDrawer),
        matching: find.byType(Scrollable),
      ),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide Balances'));
    await tester.pumpAndSettle();
    expect(find.text('PKR ••••••'), findsWidgets);

    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Log out of Budget Mate?'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await settleAuthScreen(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('All 5 HomeScreen tabs render cleanly on compact screen (320x568)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final tab in ['Accounts', 'Envelopes', 'History', 'Review']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Users can create unlimited custom envelopes, auto-rebalance to 100%, and safely delete',
      (WidgetTester tester) async {
    final ctrl = BudgetController.instance;
    expect(ctrl.envelopes.length, 4);

    final env5 = ctrl.createCustomEnvelope(
      name: 'University Fees',
      categoryNote: 'Semester tuition and books',
      targetAllocation: 40000,
      allocationPercent: 10,
      accentColor: EnvelopeIcons.colorSwatches[2],
      iconKey: 'school',
      initialBalance: 12000,
    );
    expect(ctrl.envelopes.length, 5);
    expect(ctrl.totalAllocationPercent, 100.0);

    expect(
      ExpenseCategorizer.suggest(
        'University Semester Tuition',
        availableEnvelopes: ctrl.envelopes,
      )?.envelopeId,
      env5.id,
    );

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    final newBtn = find.text('+ New');
    await tester.ensureVisible(newBtn);
    await tester.tap(newBtn);
    await tester.pumpAndSettle();
    expect(find.text('Create an envelope'), findsOneWidget);

    await tester.tap(find.text('Travel Fund'));
    await tester.pumpAndSettle();

    final createBtn = find.widgetWithText(ElevatedButton, 'Create envelope');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(ctrl.envelopes.length, 6);
    expect(ctrl.totalAllocationPercent, 100.0);
    expect(find.text('Travel Fund'), findsWidgets);

    final poolBeforeDelete = ctrl.unallocatedPool;
    expect(ctrl.deleteCustomEnvelope(env5.id), isTrue);
    expect(ctrl.envelopes.length, 5);
    expect(ctrl.unallocatedPool, poolBeforeDelete + 12000);
    expect(ctrl.totalAllocationPercent, 100.0);
  });

  testWidgets(
      'Tapping Assign funds shows confirmation sheet before distributing unallocated pool',
      (WidgetTester tester) async {
    final ctrl = BudgetController.instance;
    final initialPool = ctrl.unallocatedPool;
    final initialTotal = ctrl.totalInEnvelopes;
    expect(initialPool, greaterThan(0));

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    final assignLink = find.text('Assign funds →');
    await tester.ensureVisible(assignLink);
    await tester.tap(assignLink);
    await tester.pumpAndSettle();

    expect(find.text('Confirm Income Split'), findsOneWidget);
    expect(ctrl.unallocatedPool, initialPool);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(ctrl.unallocatedPool, initialPool);

    await tester.tap(assignLink);
    await tester.pumpAndSettle();
    final confirmBtn = find.text('Confirm & Split');
    await tester.ensureVisible(confirmBtn);
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    expect(ctrl.unallocatedPool, 0.0);
    expect(ctrl.totalInEnvelopes, initialTotal + initialPool);
  });

  testWidgets(
      'HomeScreen plays choreography on open and replays RollingBalanceText on resume',
      (WidgetTester tester) async {
    final ctrl = BudgetController.instance;
    final expectedTotal = formatCurrency(
      ctrl.totalTrackedFunds,
      currency: ctrl.currency,
    );

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    expect(find.byType(DirectionalEntrance), findsWidgets);
    expect(find.byType(RollingBalanceText), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.byType(ShaderMask), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.text(expectedTotal), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Simulate returning from background
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));

    expect(find.byType(ShaderMask), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.text(expectedTotal), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'BudgetMateMark (Standard, On dark, Single ink) and all 4 Companion expressions render cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              BudgetMateMark(size: 48, variant: BrandMarkVariant.standard),
              BudgetMateMark.onDark(size: 48),
              BudgetMateMark.singleInk(size: 48),
              BudgetMateCompanion(
                size: 56,
                expression: CompanionExpression.welcome,
              ),
              BudgetMateCompanion(
                size: 56,
                expression: CompanionExpression.guidance,
              ),
              BudgetMateCompanion(
                size: 56,
                expression: CompanionExpression.confirmed,
              ),
              BudgetMateCompanion(
                size: 56,
                expression: CompanionExpression.shortfall,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BudgetMateMark), findsNWidgets(3));
    expect(find.byType(BudgetMateCompanion), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Tapping "Check your balances →" from Review scrolls Overview cleanly back to top Hero Balance Card',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    // Scroll Overview down toward Recent activity (reproducing Video 2!)
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -600));
    await tester.pumpAndSettle();

    // Switch to Review tab and tap "Check your balances →"
    await tester.tap(find.text('Review').last);
    await tester.pumpAndSettle();

    final checkBalancesLink = find.text('Check your balances →');
    await tester.ensureVisible(checkBalancesLink);
    await tester.tap(checkBalancesLink);
    await tester.pumpAndSettle();

    // Overview should now be active AND scrolled back to the top Hero Balance Card!
    final scrollView = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView).first,
    );
    expect(scrollView.controller?.offset ?? -1, 0.0);
    expect(find.textContaining('Across all accounts'), findsOneWidget);
  });

  testWidgets(
      'Profile Settings drawer opens Monthly Report Summary preview cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Account Settings'));
    await tester.pumpAndSettle();

    await tester.drag(
      find.descendant(
        of: find.byType(AccountSettingsDrawer),
        matching: find.byType(Scrollable),
      ),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Export Monthly Report'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Report Summary'), findsOneWidget);
    expect(find.text('Export Report (PDF)'), findsOneWidget);
  });
}
