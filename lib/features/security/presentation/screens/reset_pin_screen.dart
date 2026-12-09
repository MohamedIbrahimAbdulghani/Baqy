import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/security_providers.dart';
import '../widgets/pin_keypad.dart';

class ResetPinScreen extends ConsumerStatefulWidget {
  const ResetPinScreen({super.key});

  @override
  ConsumerState<ResetPinScreen> createState() => _ResetPinScreenState();
}

class _ResetPinScreenState extends ConsumerState<ResetPinScreen> {
  int _step = 1; // 1 = enter new PIN, 2 = confirm new PIN
  String _newPin = '';
  String _enteredDigits = '';
  bool _hasError = false;
  String _errorMessage = '';
  bool _isSaving = false;

  void _onDigitTap(int digit) {
    if (_isSaving || _enteredDigits.length >= 4) return;
    setState(() {
      _hasError = false;
      _errorMessage = '';
      _enteredDigits += digit.toString();
    });

    if (_enteredDigits.length == 4) {
      _handleCompletedPin(_enteredDigits);
    }
  }

  void _onDeleteTap() {
    if (_isSaving || _enteredDigits.isEmpty) return;
    setState(() {
      _hasError = false;
      _errorMessage = '';
      _enteredDigits = _enteredDigits.substring(0, _enteredDigits.length - 1);
    });
  }

  Future<void> _handleCompletedPin(String pin) async {
    final l10n = AppLocalizations.of(context);
    if (_step == 1) {
      setState(() {
        _newPin = pin;
        _enteredDigits = '';
        _step = 2;
      });
      return;
    }

    if (pin == _newPin) {
      setState(() {
        _isSaving = true;
      });
      try {
        await ref
            .read(securitySettingsProvider.notifier)
            .completePinReset(_newPin);
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSaving = false;
          });
        }
      }
    } else {
      setState(() {
        _hasError = true;
        _errorMessage =
            l10n?.resetPinMismatchError ?? 'الرمز غير متطابق، حاول مرة أخرى';
        _enteredDigits = '';
        _step = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = _step == 1
        ? (l10n?.resetPinEnterNewTitle ?? 'أدخل رمز المرور الجديد')
        : (l10n?.resetPinConfirmNewTitle ?? 'تأكيد رمز المرور الجديد');
    final subtitle = _step == 1
        ? (l10n?.resetPinEnterNewSubtitle ??
            'اختر رمزاً مكوّناً من 4 أرقام لفتح التطبيق')
        : (l10n?.resetPinConfirmNewSubtitle ?? 'أعد كتابة الرمز نفسه للتأكيد');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: AppColors.text),
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.mainGreen.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.lock_reset_rounded,
                      size: 32,
                      color: AppColors.mainGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage.isNotEmpty ? _errorMessage : subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                    color: _hasError
                        ? AppColors.errorRed
                        : AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 32),
                PinDots(
                  length: _enteredDigits.length,
                  totalLength: 4,
                  hasError: _hasError,
                ),
                const SizedBox(height: 36),
                PinKeypad(
                  onDigitTap: _onDigitTap,
                  onDeleteTap: _onDeleteTap,
                  showBiometrics: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
