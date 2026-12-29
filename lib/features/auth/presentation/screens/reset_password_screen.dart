import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/services/auth_service.dart';

/// Screen for completing a Firebase password reset with old vs new password check.
class ResetPasswordScreen extends StatefulWidget {
  final String? oobCode;

  const ResetPasswordScreen({super.key, this.oobCode});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _authService = AuthService();
  final _codeController = TextEditingController();
  final _oldPasswordController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscureOld = true;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  bool _isVerifying = false;
  bool _isSubmitting = false;
  bool _codeVerified = false;
  bool _resetDone = false;
  String? _error;
  String _email = '';

  @override
  void initState() {
    super.initState();
    final code = _authService.extractOobCode(widget.oobCode ?? '');
    if (code.isNotEmpty) {
      _codeController.text = code;
      _verifyCode(code);
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _oldPasswordController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _verifyCode(String rawInput) async {
    final code = _authService.extractOobCode(rawInput);
    if (code.isEmpty) {
      setState(() => _error = LocaleKeys.authErrPasteLink.tr());
      return;
    }

    setState(() {
      _isVerifying = true;
      _error = null;
    });

    try {
      final email = await _authService.verifyPasswordResetCode(code);
      setState(() {
        _codeVerified = true;
        _email = email;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _submitNewPassword() async {
    if (!_formKey.currentState!.validate()) return;

    // Compare old password and new password to ensure they are not the same
    if (_oldPasswordController.text.isNotEmpty &&
        _oldPasswordController.text == _passwordController.text) {
      setState(() {
        _error = LocaleKeys.authErrSamePassword.tr();
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await _authService.confirmPasswordReset(
        oobCode: _codeController.text.trim(),
        newPassword: _passwordController.text,
      );
      setState(() => _resetDone = true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _passwordValidator(String? v) {
    if (v == null || v.isEmpty) {
      return LocaleKeys.authErrNewPasswordRequired.tr();
    }
    if (v.length < 8) return LocaleKeys.authErrPasswordShort.tr();
    if (!RegExp(r'[!@#\$&*~_\-+=]|\d').hasMatch(v)) {
      return LocaleKeys.authErrPasswordSymbol.tr();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.arrow_back_ios_new,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_resetDone)
                _buildSuccessView()
              else if (!_codeVerified)
                _buildCodeEntryView()
              else
                _buildNewPasswordView(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCodeEntryView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.lock_reset,
            color: AppColors.primaryLight,
            size: 56,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          LocaleKeys.authResetTitle.tr(),
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          LocaleKeys.authResetSubtitle.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 28),
        TextFormField(
          controller: _codeController,
          enabled: !_isVerifying,
          style: TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: LocaleKeys.authResetLinkHint.tr(),
            prefixIcon: Icon(Icons.link, color: AppColors.textSecondary),
            suffixIcon: _isVerifying
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  )
                : null,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error, fontSize: 13),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            onPressed: _isVerifying
                ? null
                : () => _verifyCode(_codeController.text),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Container(
                alignment: Alignment.center,
                child: Text(
                  LocaleKeys.authContinue.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNewPasswordView() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.password,
              color: AppColors.primaryLight,
              size: 56,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            LocaleKeys.authChoosePasswordTitle.tr(),
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            LocaleKeys.authChoosePasswordSubtitle.tr(
              namedArgs: {
                'account': _email.isNotEmpty
                    ? _email
                    : LocaleKeys.authYourAccount.tr(),
              },
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Old Password Field
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              LocaleKeys.authOldPassword.tr(),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _oldPasswordController,
            obscureText: _obscureOld,
            style: TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: '••••••••••••',
              prefixIcon: Icon(
                Icons.lock_outline,
                color: AppColors.textSecondary,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureOld ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => setState(() => _obscureOld = !_obscureOld),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return LocaleKeys.authErrOldPasswordRequired.tr();
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // New Password Field
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  LocaleKeys.authNewPasswordLabel.tr(),
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  LocaleKeys.authPasswordRule.tr(),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            style: TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: '••••••••••••',
              prefixIcon: Icon(
                Icons.lock_outline,
                color: AppColors.textSecondary,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textSecondary,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: _passwordValidator,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              LocaleKeys.authConfirmPassword.tr(),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _confirmController,
            obscureText: _obscureConfirm,
            style: TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: '••••••••••••',
              prefixIcon: Icon(
                Icons.lock_outline,
                color: AppColors.textSecondary,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textSecondary,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return LocaleKeys.authErrConfirmRequired.tr();
              }
              if (v != _passwordController.text) {
                return LocaleKeys.authErrPasswordsMismatch.tr();
              }
              return null;
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              onPressed: _isSubmitting ? null : _submitNewPassword,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Container(
                  alignment: Alignment.center,
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          LocaleKeys.authResetPasswordBtn.tr(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.check_circle_outline,
            color: AppColors.success,
            size: 56,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          LocaleKeys.authPasswordUpdatedTitle.tr(),
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          LocaleKeys.authPasswordUpdatedBody.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            onPressed: () => AppRouter.goToAuth(context),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Container(
                alignment: Alignment.center,
                child: Text(
                  LocaleKeys.authGoToLogin.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
