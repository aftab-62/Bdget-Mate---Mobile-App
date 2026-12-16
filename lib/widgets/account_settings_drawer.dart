import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/budget_models.dart';
import '../services/auth_service.dart';
import '../services/budget_controller.dart';
import '../theme/app_theme.dart';
import 'morphing_auth_button.dart';
import 'slate_logo.dart';
import 'slate_text_field.dart';

/// Flagship Profile & Account Settings slide-in drawer for Budget Mate.
class AccountSettingsDrawer extends StatefulWidget {
  final int activeEnvelopeCount;
  final double totalBalance;
  final bool hideBalances;
  final ValueChanged<bool> onHideBalancesChanged;
  final VoidCallback onProfileUpdated;
  final VoidCallback onLogoutConfirmed;

  const AccountSettingsDrawer({
    super.key,
    required this.activeEnvelopeCount,
    required this.totalBalance,
    required this.hideBalances,
    required this.onHideBalancesChanged,
    required this.onProfileUpdated,
    required this.onLogoutConfirmed,
  });

  @override
  State<AccountSettingsDrawer> createState() => _AccountSettingsDrawerState();
}

class _AccountSettingsDrawerState extends State<AccountSettingsDrawer> {
  bool _spendingAlertsEnabled = true;
  bool _biometricLockEnabled = false;

  String get _selectedCurrency => BudgetController.instance.currency;
  String get _cycleStartDay => BudgetController.instance.cycleStartDay;
  int get _alertThresholdPercent =>
      BudgetController.instance.alertThresholdPercent;

  String _formatBalance(double value) {
    final raw = value.toStringAsFixed(0);
    final formatted = raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '$_selectedCurrency $formatted';
  }

  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? LedgerColors.shortfall : LedgerColors.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  void _openEditProfileSheet() {
    HapticFeedback.selectionClick();
    final user = AuthService.instance.activeUser;
    final nameController = TextEditingController(text: user.fullName);
    final emailController = TextEditingController(text: user.email);
    final phoneController = TextEditingController(text: user.phone);
    String? errorMsg;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: LedgerColors.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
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
                    _buildSheetHandle(),
                    const SizedBox(height: 18),
                    Text(
                      'Edit Profile',
                      style: LedgerTypography.serif(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Update your personal account details.',
                      style: TextStyle(
                        color: LedgerColors.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SlateTextField(
                      label: 'Full name',
                      hintText: 'Enter your full name',
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      enabled: !saving,
                      onChanged: (_) {
                        if (errorMsg != null) {
                          setModalState(() => errorMsg = null);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    SlateTextField(
                      label: 'Email address',
                      hintText: 'Enter your email',
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !saving,
                      onChanged: (_) {
                        if (errorMsg != null) {
                          setModalState(() => errorMsg = null);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    SlateTextField(
                      label: 'Phone number',
                      hintText: '+92 300 1234567',
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      enabled: !saving,
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    MorphingAuthButton(
                      label: 'Save changes',
                      isLoading: saving,
                      onPressed: () async {
                        setModalState(() {
                          saving = true;
                          errorMsg = null;
                        });
                        await Future<void>.delayed(
                          const Duration(milliseconds: 550),
                        );
                        final result = AuthService.instance.updateProfile(
                          fullName: nameController.text,
                          email: emailController.text,
                          phone: phoneController.text,
                        );
                        if (!context.mounted) return;
                        if (!result.success) {
                          setModalState(() {
                            saving = false;
                            errorMsg = result.errorMessage;
                          });
                          return;
                        }
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                        if (mounted) {
                          setState(() {});
                          widget.onProfileUpdated();
                          _showToast('Profile updated successfully.');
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
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        nameController.dispose();
        emailController.dispose();
        phoneController.dispose();
      });
    });
  }

  void _openChangePasswordSheet() {
    HapticFeedback.selectionClick();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: LedgerColors.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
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
                    _buildSheetHandle(),
                    const SizedBox(height: 18),
                    Text(
                      'Security & Password',
                      style: LedgerTypography.serif(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Keep your Budget Mate account secure with a strong password.',
                      style: TextStyle(
                        color: LedgerColors.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SlateTextField(
                      label: 'Current password',
                      hintText: '••••••••',
                      controller: currentCtrl,
                      isPassword: true,
                      enabled: !saving,
                    ),
                    const SizedBox(height: 14),
                    SlateTextField(
                      label: 'New password',
                      hintText: '••••••••',
                      controller: newCtrl,
                      isPassword: true,
                      enabled: !saving,
                    ),
                    const SizedBox(height: 14),
                    SlateTextField(
                      label: 'Confirm new password',
                      hintText: '••••••••',
                      controller: confirmCtrl,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      enabled: !saving,
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: LedgerColors.shortfall,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    MorphingAuthButton(
                      label: 'Update password',
                      isLoading: saving,
                      onPressed: () async {
                        if (newCtrl.text.trim() != confirmCtrl.text.trim()) {
                          setModalState(
                            () => errorMsg = 'New passwords do not match.',
                          );
                          return;
                        }
                        setModalState(() {
                          saving = true;
                          errorMsg = null;
                        });
                        await Future<void>.delayed(
                          const Duration(milliseconds: 550),
                        );
                        final result = AuthService.instance.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        if (!context.mounted) return;
                        if (!result.success) {
                          setModalState(() {
                            saving = false;
                            errorMsg = result.errorMessage;
                          });
                          return;
                        }
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                        if (mounted) {
                          _showToast('Password updated securely.');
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
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        currentCtrl.dispose();
        newCtrl.dispose();
        confirmCtrl.dispose();
      });
    });
  }

  void _openBudgetPreferencesSheet() {
    HapticFeedback.selectionClick();
    String tempCurrency = _selectedCurrency;
    String tempCycle = _cycleStartDay;
    int tempThreshold = _alertThresholdPercent;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: LedgerColors.page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSheetHandle(),
                    const SizedBox(height: 18),
                    Text(
                      'Budget Preferences',
                      style: LedgerTypography.serif(fontSize: 22),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Primary Currency',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: LedgerColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['PKR', 'USD', 'GBP', 'AED'].map((curr) {
                        final selected = tempCurrency == curr;
                        return ChoiceChip(
                          label: Text(curr),
                          selected: selected,
                          selectedColor: LedgerColors.primaryAction,
                          backgroundColor: LedgerColors.field,
                          labelStyle: TextStyle(
                            color: selected
                                ? LedgerColors.field
                                : LedgerColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: selected
                                  ? LedgerColors.primaryAction
                                  : LedgerColors.divider,
                            ),
                          ),
                          showCheckmark: false,
                          onSelected: (_) =>
                              setModalState(() => tempCurrency = curr),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Monthly Cycle Start',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: LedgerColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        '1st of month',
                        '15th of month',
                        '25th of month',
                      ].map((cycle) {
                        final selected = tempCycle == cycle;
                        return ChoiceChip(
                          label: Text(cycle),
                          selected: selected,
                          selectedColor: LedgerColors.primaryAction,
                          backgroundColor: LedgerColors.field,
                          labelStyle: TextStyle(
                            color: selected
                                ? LedgerColors.field
                                : LedgerColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: selected
                                  ? LedgerColors.primaryAction
                                  : LedgerColors.divider,
                            ),
                          ),
                          showCheckmark: false,
                          onSelected: (_) =>
                              setModalState(() => tempCycle = cycle),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Envelope Warning Threshold',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: LedgerColors.text,
                          ),
                        ),
                        Text(
                          '$tempThreshold%',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: LedgerColors.primaryAction,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: tempThreshold.toDouble(),
                      min: 50,
                      max: 95,
                      divisions: 9,
                      activeColor: LedgerColors.primaryAction,
                      inactiveColor: LedgerColors.divider,
                      onChanged: (val) =>
                          setModalState(() => tempThreshold = val.round()),
                    ),
                    const SizedBox(height: 10),
                    MorphingAuthButton(
                      label: 'Apply preferences',
                      isLoading: false,
                      onPressed: () {
                        BudgetController.instance.updatePreferences(
                          currency: tempCurrency,
                          cycleStartDay: tempCycle,
                          alertThresholdPercent: tempThreshold,
                        );
                        setState(() {});
                        Navigator.of(sheetContext).pop();
                        _showToast(
                          'Preferences saved ($tempCurrency • $tempCycle).',
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openMonthlyReportSheet() {
    HapticFeedback.selectionClick();
    final ctrl = BudgetController.instance;
    final curr = ctrl.currency;
    final hidden = ctrl.hideBalances;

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
                _buildSheetHandle(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const BudgetMateMark(size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly Report Summary',
                            style: LedgerTypography.serif(fontSize: 19),
                          ),
                          Text(
                            formatLedgerPeriod(curr),
                            style: const TextStyle(
                              fontSize: 12,
                              color: LedgerColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: LedgerColors.field,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: LedgerColors.divider),
                  ),
                  child: Column(
                    children: [
                      _ReportMetricRow(
                        label: 'Total tracked funds',
                        value: formatCurrency(
                          ctrl.totalTrackedFunds,
                          currency: curr,
                          hidden: hidden,
                        ),
                      ),
                      const Divider(color: LedgerColors.divider),
                      _ReportMetricRow(
                        label: 'Active accounts / envelopes',
                        value:
                            '${ctrl.accounts.length} accounts · ${ctrl.envelopes.length} envelopes',
                      ),
                      const Divider(color: LedgerColors.divider),
                      _ReportMetricRow(
                        label: 'Earned income (month)',
                        value: formatCurrency(
                          ctrl.earnedIncomeThisMonth,
                          currency: curr,
                          hidden: hidden,
                        ),
                        valueColor: LedgerColors.incomeGreen,
                      ),
                      const Divider(color: LedgerColors.divider),
                      _ReportMetricRow(
                        label: 'Recorded expenses (month)',
                        value: formatCurrency(
                          ctrl.recordedExpensesThisMonth,
                          currency: curr,
                          hidden: hidden,
                        ),
                      ),
                      const Divider(color: LedgerColors.divider),
                      _ReportMetricRow(
                        label: 'Net cash flow',
                        value: formatCurrency(
                          ctrl.netChangeThisMonth,
                          currency: curr,
                          hidden: hidden,
                        ),
                        valueColor: ctrl.netChangeThisMonth >= 0
                            ? LedgerColors.incomeGreen
                            : LedgerColors.shortfall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).pop();
                      _showToast(
                        'Budget Mate monthly report exported (${formatLedgerPeriod(curr)}).',
                      );
                    },
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Export Report (PDF)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LedgerColors.primaryAction,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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

  void _openHelpAboutSheet() {
    HapticFeedback.selectionClick();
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
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSheetHandle(),
                const SizedBox(height: 18),
                const LedgerBirdMascot(
                  size: 68,
                  expression: CompanionExpression.welcome,
                ),
                const SizedBox(height: 10),
                const BudgetMateLogo(
                  fontSize: 22,
                  markSize: 30,
                  color: LedgerColors.primaryAction,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Version 2.0 • Personal Finance Companion',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: LedgerColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: LedgerColors.field,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: LedgerColors.divider),
                  ),
                  child: const Text(
                    'Every rupee has a purpose. Track where your money is held across accounts, reserve funds in envelopes, check affordability before spending, and review your monthly cash flow.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: LedgerColors.secondaryText,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LedgerColors.primaryAction,
                      foregroundColor: LedgerColors.field,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Done',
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

  Future<void> _confirmLogout() async {
    HapticFeedback.mediumImpact();
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: LedgerColors.field,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: LedgerColors.cautionSurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    color: LedgerColors.shortfall,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Log out of Budget Mate?',
                  textAlign: TextAlign.center,
                  style: LedgerTypography.serif(fontSize: 19),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your accounts and envelopes remain saved. You can sign back in anytime.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: LedgerColors.secondaryText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: LedgerColors.divider),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: LedgerColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LedgerColors.shortfall,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Log out',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shouldLogout == true && mounted) {
      Navigator.of(context).pop();
      widget.onLogoutConfirmed();
    }
  }

  Widget _buildSheetHandle() {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: LedgerColors.divider,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = (screenWidth * 0.86).clamp(280.0, 365.0);
    final user = AuthService.instance.activeUser;
    final accountsCount = BudgetController.instance.accounts.length;

    return Drawer(
      width: drawerWidth,
      backgroundColor: LedgerColors.page,
      elevation: 16,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(24)),
        child: Column(
          children: [
            // 1. Flagship Royal Indigo Gradient Profile Header
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3E52DC), Color(0xFF2737AE)],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Brand + Close row
                      Row(
                        children: [
                          const BudgetMateMark.onDark(size: 26),
                          const SizedBox(width: 9),
                          const Expanded(
                            child: Text(
                              'ACCOUNT SETTINGS',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFD8E0FC),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).pop();
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // User Profile Avatar + Info + Quick Edit pill
                      Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.14,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    user.initials,
                                    style: const TextStyle(
                                      color: LedgerColors.primaryAction,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 1,
                                bottom: 1,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF34D399),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF2E40BD),
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFD8E0FC),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: _openEditProfileSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Edit',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3-Metric Frosted Snapshot Bar
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Accounts',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Color(0xFFD8E0FC),
                                      fontSize: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$accountsCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 24,
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Envelopes',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Color(0xFFD8E0FC),
                                      fontSize: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.activeEnvelopeCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 24,
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Total Balance',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Color(0xFFD8E0FC),
                                      fontSize: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.hideBalances
                                        ? '$_selectedCurrency ••••••'
                                        : _formatBalance(widget.totalBalance),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LedgerTypography.figure(
                                      fontSize: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. Scrollable Cohesive Brand-Tinted Settings List
            Expanded(
              child: ListView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  _buildSectionLabel('ACCOUNT'),
                  const SizedBox(height: 8),
                  _buildSettingsCard([
                    _SettingsNavTile(
                      icon: Icons.person_outline_rounded,
                      iconBg: LedgerColors.guidance,
                      iconColor: LedgerColors.primaryAction,
                      title: 'Edit Profile',
                      subtitle: 'Name, email & phone number',
                      onTap: _openEditProfileSheet,
                    ),
                    _SettingsNavTile(
                      icon: Icons.lock_outline_rounded,
                      iconBg: LedgerColors.guidance,
                      iconColor: LedgerColors.primaryAction,
                      title: 'Security & Password',
                      subtitle: 'Change password & protection',
                      onTap: _openChangePasswordSheet,
                    ),
                    _SettingsNavTile(
                      icon: Icons.tune_rounded,
                      iconBg: const Color(0xFFECFDF5),
                      iconColor: LedgerColors.family,
                      title: 'Budget Preferences',
                      subtitle:
                          '$_selectedCurrency • $_cycleStartDay • $_alertThresholdPercent% alert',
                      onTap: _openBudgetPreferencesSheet,
                    ),
                  ]),

                  const SizedBox(height: 18),
                  _buildSectionLabel('PREFERENCES'),
                  const SizedBox(height: 8),
                  _buildSettingsCard([
                    _SettingsToggleTile(
                      icon: Icons.notifications_active_outlined,
                      iconBg: const Color(0xFFFEF3C7),
                      iconColor: const Color(0xFFD97706),
                      title: 'Spending Alerts',
                      subtitle: 'Envelope threshold reminders',
                      value: _spendingAlertsEnabled,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setState(() => _spendingAlertsEnabled = val);
                      },
                    ),
                    _SettingsToggleTile(
                      icon: Icons.fingerprint_rounded,
                      iconBg: const Color(0xFFECFDF5),
                      iconColor: LedgerColors.incomeGreen,
                      title: 'Biometric Lock',
                      subtitle: 'Require fingerprint on launch',
                      value: _biometricLockEnabled,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setState(() => _biometricLockEnabled = val);
                      },
                    ),
                    _SettingsToggleTile(
                      icon: Icons.visibility_off_outlined,
                      iconBg: LedgerColors.guidance,
                      iconColor: LedgerColors.primaryAction,
                      title: 'Hide Balances',
                      subtitle: 'Mask amounts across all screens',
                      value: widget.hideBalances,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        widget.onHideBalancesChanged(val);
                      },
                    ),
                  ]),

                  const SizedBox(height: 18),
                  _buildSectionLabel('REPORTS & SUPPORT'),
                  const SizedBox(height: 8),
                  _buildSettingsCard([
                    _SettingsNavTile(
                      icon: Icons.description_outlined,
                      iconBg: LedgerColors.guidance,
                      iconColor: LedgerColors.primaryAction,
                      title: 'Export Monthly Report',
                      subtitle: 'Preview & save monthly PDF summary',
                      onTap: _openMonthlyReportSheet,
                    ),
                    _SettingsNavTile(
                      icon: Icons.help_outline_rounded,
                      iconBg: const Color(0xFFF1F5F9),
                      iconColor: LedgerColors.secondaryText,
                      title: 'Help & About',
                      subtitle: 'Budget Mate v2.0',
                      onTap: _openHelpAboutSheet,
                    ),
                  ]),
                ],
              ),
            ),

            // 3. Pinned Bottom Log Out Footer
            Container(
              decoration: const BoxDecoration(
                color: LedgerColors.field,
                border: Border(
                  top: BorderSide(color: LedgerColors.divider, width: 1),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Material(
                    color: LedgerColors.cautionSurface,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: _confirmLogout,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: LedgerColors.cautionBorder,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              color: LedgerColors.shortfall,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Log Out',
                              style: TextStyle(
                                color: LedgerColors.shortfall,
                                fontSize: 14,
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
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: LedgerColors.mutedText,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> tiles) {
    return Container(
      decoration: BoxDecoration(
        color: LedgerColors.field,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LedgerColors.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            for (int i = 0; i < tiles.length; i++) ...[
              tiles[i],
              if (i < tiles.length - 1)
                const Divider(
                  height: 1,
                  indent: 58,
                  color: LedgerColors.divider,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _ReportMetricRow({
    required this.label,
    required this.value,
    this.valueColor = LedgerColors.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: LedgerColors.secondaryText,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: LedgerTypography.figure(
              fontSize: 13.5,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsNavTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: LedgerColors.text,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: LedgerColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: LedgerColors.mutedText,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: LedgerColors.text,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: LedgerColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Transform.scale(
              scale: 0.82,
              child: Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeTrackColor: LedgerColors.primaryAction,
                activeThumbColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
