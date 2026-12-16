import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Crisp Ledger white input field with dark-pine hairline border (`#6B827B`),
/// focused `#116452` stroke, and clean password visibility toggle matching
/// `Foundations • Ledger.png` and `01/Create account.png`.
class SlateTextField extends StatefulWidget {
  final String label;
  final String hintText;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool isPassword;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final String? errorText;
  final String? helperText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final double fieldHeight;
  final bool showTextPasswordToggle;

  const SlateTextField({
    super.key,
    required this.label,
    required this.hintText,
    required this.controller,
    this.focusNode,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.fieldHeight = 48.0,
    this.showTextPasswordToggle = false,
  });

  @override
  State<SlateTextField> createState() => _SlateTextFieldState();
}

class _SlateTextFieldState extends State<SlateTextField> {
  FocusNode? _internalFocusNode;
  bool _isFocused = false;
  late bool _obscureText;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
    _effectiveFocusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant SlateTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
        _onFocusChange,
      );
      _effectiveFocusNode.addListener(_onFocusChange);
      _isFocused = _effectiveFocusNode.hasFocus;
    }
  }

  void _onFocusChange() {
    if (!mounted) return;
    final focused = _effectiveFocusNode.hasFocus;
    if (focused != _isFocused) {
      setState(() => _isFocused = focused);
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_onFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final borderColor = hasError
        ? LedgerColors.shortfall
        : _isFocused
        ? LedgerColors.primaryAction
        : LedgerColors.inputBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            color: LedgerColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          height: widget.fieldHeight,
          decoration: BoxDecoration(
            color: LedgerColors.field,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: _isFocused || hasError ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: widget.controller,
            focusNode: _effectiveFocusNode,
            enabled: widget.enabled,
            obscureText: _obscureText,
            obscuringCharacter: '•',
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: const TextStyle(
              color: LedgerColors.text,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.only(
                left: 14,
                right: (widget.isPassword && !widget.showTextPasswordToggle)
                    ? 6
                    : 14,
                top: 12,
                bottom: 12,
              ),
              hintText: widget.hintText,
              hintStyle: TextStyle(
                color: AppColors.hintText,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                letterSpacing: widget.isPassword ? 1.8 : 0.1,
              ),
              suffixIcon: (widget.isPassword && !widget.showTextPasswordToggle)
                  ? IconButton(
                      splashRadius: 20,
                      onPressed: widget.enabled
                          ? () => setState(() => _obscureText = !_obscureText)
                          : null,
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          _obscureText
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          key: ValueKey(_obscureText),
                          color: LedgerColors.secondaryText,
                          size: 19,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
        if (widget.helperText != null ||
            (widget.isPassword && widget.showTextPasswordToggle)) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.helperText != null)
                Flexible(
                  child: Text(
                    widget.helperText!,
                    style: const TextStyle(
                      color: LedgerColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              if (widget.isPassword && widget.showTextPasswordToggle)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.enabled
                      ? () => setState(() => _obscureText = !_obscureText)
                      : null,
                  child: Text(
                    _obscureText ? 'Show password' : 'Hide password',
                    style: const TextStyle(
                      color: LedgerColors.primaryAction,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
        AnimatedSize(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.only(top: 5, left: 2),
                  child: Text(
                    widget.errorText!,
                    style: const TextStyle(
                      color: LedgerColors.shortfall,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
