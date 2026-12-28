import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/security/biometric_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../auth/data/services/biometric_login_service.dart';
import '../data/services/account_security_service.dart';

/// Shown when the user enables "Biometric Sign-In" from Profile.
/// Asks for the current password once so we can store the credential
/// encrypted on-device — after that, the login screen offers a
/// fingerprint/face button instead of requiring the password.
class EnableBiometricSheet extends StatefulWidget {
  const EnableBiometricSheet({super.key});

  /// Returns true when credentials were stored successfully.
  static Future<bool> show(BuildContext context) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const EnableBiometricSheet(),
    );
    return result ?? false;
  }

  @override
  State<EnableBiometricSheet> createState() => _EnableBiometricSheetState();
}

class _EnableBiometricSheetState extends State<EnableBiometricSheet> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();

  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final security = getIt<AccountSecurityService>();
    final biometrics = getIt<BiometricService>();
    final store = getIt<BiometricLoginService>();

    // 1. Verify the password belongs to this account.
    final verifyError =
        await security.verifyPassword(_passwordCtrl.text);
    if (verifyError != null) {
      _fail(verifyError);
      return;
    }

    // 2. Confirm a real biometric is present.
    final bioOk = await biometrics.authenticateBiometricOnly(
      reason: LocaleKeys.biometricEnableReason.tr(),
    );
    if (!bioOk) {
      _fail(LocaleKeys.biometricEnableFailed.tr());
      return;
    }

    // 3. Store the credential encrypted on this device.
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    try {
      await store.saveCredentials(
        email: email,
        password: _passwordCtrl.text,
      );
    } catch (_) {
      _fail(LocaleKeys.biometricEnableFailed.tr());
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                children: [
                  Icon(
                    Icons.fingerprint_rounded,
                    color: AppColors.primaryLight,
                    size: 26.sp,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      LocaleKeys.enableBiometricSignIn.tr(),
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4.h),
              Text(
                LocaleKeys.enableBiometricSignInSubtitle.tr(),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              SizedBox(height: 18.h),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                validator: (v) => (v == null || v.isEmpty)
                    ? LocaleKeys.fieldRequired.tr()
                    : null,
                decoration: InputDecoration(
                  labelText: LocaleKeys.currentPassword.tr(),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              if (_error != null) ...[
                SizedBox(height: 12.h),
                Text(
                  _error!,
                  style: TextStyle(color: AppColors.error, fontSize: 12.sp),
                ),
              ],
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: _loading
                      ? SizedBox(
                          width: 20.sp,
                          height: 20.sp,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          LocaleKeys.enableBiometricSignIn.tr(),
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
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
