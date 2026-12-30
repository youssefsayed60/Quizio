import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/security/biometric_service.dart';
import '../../../../core/supabase/supabase_db.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/models/education_models.dart';
import '../../data/repositories/education_repository.dart';
import '../widgets/auth/sign_up_education_section.dart';
import '../../data/services/biometric_login_service.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/auth/auth_header.dart';
import '../widgets/auth/auth_system_buttons.dart';
import '../widgets/auth/auth_toggle_tabs.dart';
import '../widgets/auth/social_login_buttons.dart';
import '../widgets/auth/auth_submit_button.dart';
import '../widgets/auth/success_dialog.dart';
import '../widgets/auth/verification_dialog.dart';
import '../widgets/auth/validation_dialog.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthBloc(),
      child: const AuthView(),
    );
  }
}

class AuthView extends StatefulWidget {
  const AuthView({super.key});

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  bool isSignUp = false; // true = Sign Up, false = Log In

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _agreeToTerms = false;
  bool _biometricReady = false;
  bool _biometricLoading = false;
  bool _showEducationErrors = false;

  EducationSelection _educationSelection = const EducationSelection(
    status: EducationStatus.universityStudent,
  );

  @override
  void initState() {
    super.initState();
    _checkBiometricLogin();
  }

  Future<void> _checkBiometricLogin() async {
    try {
      final hasCreds = await getIt<BiometricLoginService>().hasCredentials();
      final available = await getIt<BiometricService>().isAvailable();
      if (mounted) {
        setState(() => _biometricReady = hasCreds && available);
      }
    } catch (_) {}
  }

  Future<void> _biometricLogin() async {
    if (_biometricLoading) return;
    setState(() => _biometricLoading = true);
    try {
      final ok = await getIt<BiometricService>().authenticate(
        reason: LocaleKeys.biometricSignInReason.tr(),
      );
      if (!ok) return;
      final creds = await getIt<BiometricLoginService>().readCredentials();
      if (creds == null || !mounted) return;
      context.read<AuthBloc>().add(
        AuthLoginRequested(email: creds.email, password: creds.password),
      );
    } finally {
      if (mounted) setState(() => _biometricLoading = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  List<String> _missingEducationFields() {
    final sel = _educationSelection;
    switch (sel.status) {
      case EducationStatus.schoolStudent:
        return [
          if (sel.school == null) LocaleKeys.eduSchoolLabel.tr(),
          if (sel.school != null && sel.grade == null)
            LocaleKeys.eduGradeLabel.tr(),
        ];
      case EducationStatus.universityStudent:
        return [
          if (sel.university == null) LocaleKeys.eduUniversityLabel.tr(),
          if (sel.university != null && sel.faculty == null)
            LocaleKeys.eduFacultyLabel.tr(),
          if (sel.faculty != null && sel.department == null)
            LocaleKeys.eduDepartmentLabel.tr(),
          if (sel.department != null && sel.academicYear == null)
            LocaleKeys.eduAcademicYearLabel.tr(),
        ];
      case EducationStatus.graduated:
        return [
          if (sel.university == null) LocaleKeys.eduUniversityLabel.tr(),
          if (sel.university != null && sel.faculty == null)
            LocaleKeys.eduFacultyLabel.tr(),
          if (sel.faculty != null && sel.department == null)
            LocaleKeys.eduDepartmentLabel.tr(),
          if (sel.department != null && sel.graduationYear == null)
            LocaleKeys.eduGraduationYearLabel.tr(),
        ];
    }
  }

  void _submit(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    if (isSignUp) {
      setState(() => _showEducationErrors = true);
      final missingEdu = _missingEducationFields();
      final missing = <String>[
        if (_usernameController.text.trim().isEmpty)
          LocaleKeys.authUsernameLabel.tr(),
        ...missingEdu,
        if (_emailController.text.trim().isEmpty)
          LocaleKeys.authEmailLabel.tr(),
        if (_passwordController.text.isEmpty)
          LocaleKeys.authPasswordLabel.tr(),
      ];

      if (missing.isNotEmpty || !_agreeToTerms) {
        final buffer = StringBuffer(
          '${LocaleKeys.authValidationIntro.tr()}\n',
        );
        if (missing.isNotEmpty) {
          buffer.write(
            '• ${LocaleKeys.authValidationFillIn.tr(namedArgs: {'fields': missing.join(', ')})}\n',
          );
        }
        if (!_agreeToTerms) {
          buffer.write('• ${LocaleKeys.authValidationTerms.tr()}');
        }
        showValidationDialog(context, buffer.toString());
        return;
      }
    }

    if (!_formKey.currentState!.validate()) return;

    final authBloc = context.read<AuthBloc>();
    debugPrint(
      '[UI] submit: isSignUp=$isSignUp, email=${_emailController.text}, username=${_usernameController.text}, status=${_educationSelection.status.code}',
    );

    if (isSignUp) {
      String academicField = '';
      String academicYear = '';
      switch (_educationSelection.status) {
        case EducationStatus.schoolStudent:
          academicField =
              _educationSelection.school?.localizedName(isArabic) ?? '';
          academicYear =
              _educationSelection.grade?.localizedName(isArabic) ?? '';
          break;
        case EducationStatus.universityStudent:
          final fac =
              _educationSelection.faculty?.localizedName(isArabic) ?? '';
          final dep =
              _educationSelection.department?.localizedName(isArabic) ?? '';
          academicField = [fac, dep].where((e) => e.isNotEmpty).join(' • ');
          academicYear =
              _educationSelection.academicYear?.localizedName(isArabic) ?? '';
          break;
        case EducationStatus.graduated:
          final fac =
              _educationSelection.faculty?.localizedName(isArabic) ?? '';
          final dep =
              _educationSelection.department?.localizedName(isArabic) ?? '';
          academicField = [fac, dep].where((e) => e.isNotEmpty).join(' • ');
          academicYear = _educationSelection.graduationYear != null
              ? '${_educationSelection.graduationYear}'
              : '';
          break;
      }

      authBloc.add(
        AuthSignUpRequested(
          email: _emailController.text,
          password: _passwordController.text,
          username: _usernameController.text,
          universityName: _educationSelection.resolvedUniversityOrSchoolName(
            isArabic,
          ),
          educationalLevel: _educationSelection.educationalLevelLabel,
          academicField: academicField,
          academicYear: academicYear,
          educationSelection: _educationSelection,
          isArabic: isArabic,
        ),
      );
    } else {
      authBloc.add(
        AuthLoginRequested(
          email: _emailController.text,
          password: _passwordController.text,
        ),
      );
    }
  }

  void _showMessage(BuildContext context, String msg, {bool isError = false}) {
    if (isError) {
      AppSnackBar.showError(context, msg);
    } else {
      AppSnackBar.showSuccess(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          void goToApp() {
            AppRouter.goHome(context);
          }

          if (state.provider == 'google' || state.provider == 'apple') {
            // Social login: account already saved in Supabase — go straight to the app
            showSuccessDialog(
              context,
              state.provider == 'google'
                  ? LocaleKeys.authLoginSuccessGoogle.tr()
                  : LocaleKeys.authLoginSuccessApple.tr(),
              goToApp,
            );
          } else if (state.provider == 'email_signup' &&
              !SupabaseDb.isEmailVerified()) {
            // New email account: must verify email first when Confirm Email is enabled
            showVerificationDialog(
              context,
              email: state.user.email,
              onVerified: goToApp,
            );
          } else {
            showSuccessDialog(
              context,
              LocaleKeys.authLoginSuccessBack.tr(),
              goToApp,
            );
          }
        } else if (state is AuthEmailVerificationRequired) {
          // Login succeeded but email is not verified yet — show the verify popup
          showVerificationDialog(
            context,
            email: state.user.email,
            onVerified: () => AppRouter.goHome(context),
          );
        } else if (state is AuthPasswordResetSent) {
          _showMessage(context, LocaleKeys.authPasswordResetSent.tr());
        } else if (state is AuthError) {
          _showMessage(context, state.message, isError: true);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AuthSystemButtons(),
                    ),
                    const SizedBox(height: 8),
                    const AuthHeader(),
                    const SizedBox(height: 20),
                    AuthToggleTabs(
                      isSignUp: isSignUp,
                      onToggle: (val) {
                        setState(() {
                          isSignUp = val;
                          _showEducationErrors = false;
                          _formKey.currentState?.reset();
                        });
                        if (val) {
                          unawaited(
                            getIt<EducationRepository>()
                                .syncAllPendingAndCatalog(),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    SocialLoginButtons(
                      onSocialLogin: (provider) {
                        debugPrint('[UI] social login tapped: $provider');
                        if (provider == 'Google') {
                          context.read<AuthBloc>().add(
                            const AuthGoogleSignInRequested(),
                          );
                        } else {
                          context.read<AuthBloc>().add(
                            const AuthAppleSignInRequested(),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 20),

                    // Username / Account ID Field (Only for Sign Up - Optional, auto-generated if empty)
                    Visibility(
                      visible: isSignUp,
                      maintainState: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                LocaleKeys.authUsernameLabel.tr(),
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _usernameController,
                            style: TextStyle(color: AppColors.textPrimary),
                            decoration: InputDecoration(
                              hintText: 'alex_morgan',
                              prefixIcon: Icon(
                                Icons.alternate_email,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            validator: (v) {
                              if (isSignUp && (v == null || v.trim().isEmpty)) {
                                return LocaleKeys.authErrUsernameRequired.tr();
                              }
                              if (v != null &&
                                  v.trim().isNotEmpty &&
                                  v.trim().length < 3) {
                                return LocaleKeys.authErrUsernameShort.tr();
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    // Email / Account Input Field
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            LocaleKeys.authEmailLabel.tr(),
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'alex@university.edu',
                        prefixIcon: Icon(
                          Icons.mail_outline,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return isSignUp
                              ? LocaleKeys.authErrEmailRequiredSignup.tr()
                              : LocaleKeys.authErrEmailRequiredLogin.tr();
                        }
                        if (isSignUp && !v.contains('@')) {
                          return LocaleKeys.authErrEmailInvalid.tr();
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            LocaleKeys.authPasswordLabel.tr(),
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
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return LocaleKeys.authErrPasswordRequired.tr();
                        }
                        if (v.length < 8) {
                          return LocaleKeys.authErrPasswordShort.tr();
                        }
                        if (!RegExp(r'[!@#\$&*~_\-+=]|\d').hasMatch(v)) {
                          return LocaleKeys.authErrPasswordSymbol.tr();
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Education Information & Terms (Only for Sign Up)
                    Visibility(
                      visible: isSignUp,
                      maintainState: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SignUpEducationSection(
                            selection: _educationSelection,
                            showValidationErrors: _showEducationErrors,
                            onChanged: (selection) {
                              setState(() {
                                _educationSelection = selection;
                              });
                            },
                          ),

                          Row(
                            children: [
                              Checkbox(
                                value: _agreeToTerms,
                                activeColor: AppColors.primary,
                                onChanged: (v) =>
                                    setState(() => _agreeToTerms = v ?? true),
                              ),
                              Expanded(
                                child: Text(
                                  LocaleKeys.authAgreeTerms.tr(),
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    AuthSubmitButton(
                      isSignUp: isSignUp,
                      isLoading: isLoading,
                      onPressed: () => _submit(context),
                    ),
                    const SizedBox(height: 20),
                    if (!isSignUp) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context)
                              .pushNamed(AppRoutes.forgotPassword);
                        },
                        child: Text(
                          LocaleKeys.authForgotPassword.tr(),
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      if (_biometricReady) ...[
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(child: Divider(color: AppColors.border)),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                LocaleKeys.orSignInWith.tr(),
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: Material(
                            color: AppColors.surface,
                            shape: CircleBorder(
                              side: BorderSide(color: AppColors.border),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _biometricLoading ? null : _biometricLogin,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: _biometricLoading
                                    ? SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primaryLight,
                                        ),
                                      )
                                    : Icon(
                                        Icons.fingerprint_rounded,
                                        size: 30,
                                        color: AppColors.primaryLight,
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            LocaleKeys.biometricSignIn.tr(),
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
