import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/auth/auth_header.dart';
import '../widgets/auth/auth_toggle_tabs.dart';
import '../widgets/auth/social_login_buttons.dart';
import '../widgets/auth/education_level_grid.dart';
import '../widgets/auth/auth_submit_button.dart';
import '../widgets/auth/success_dialog.dart';
import '../widgets/auth/verification_dialog.dart';
import 'test_success_screen.dart';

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
  bool isSignUp = true; // true = Sign Up, false = Log In

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _universityController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _agreeToTerms = true;

  String _selectedEducationalLevel = 'University / College';

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _universityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (isSignUp && !_agreeToTerms) {
      _showMessage(context, 'Please agree to the Terms of Service & Privacy Policy');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final authBloc = context.read<AuthBloc>();
    debugPrint('[UI] submit: isSignUp=$isSignUp, email=${_emailController.text}, username=${_usernameController.text}, uni=${_universityController.text}, level=$_selectedEducationalLevel');

    if (isSignUp) {
      authBloc.add(
        AuthSignUpRequested(
          email: _emailController.text,
          password: _passwordController.text,
          username: _usernameController.text,
          universityName: _universityController.text,
          educationalLevel: _selectedEducationalLevel,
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

  void _showMessage(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.surface),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        debugPrint('[UI] AuthState -> ${state.runtimeType}${state is AuthAuthenticated ? ' provider=${state.provider}' : ''}${state is AuthError ? ' msg=${state.message}' : ''}');
        if (state is AuthAuthenticated) {
          void goToApp() {
            debugPrint('[UI] navigating to TestSuccessScreen');
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const TestSuccessScreen()),
            );
          }

          if (state.provider == 'google' || state.provider == 'apple') {
            // Social login: account already saved in Firestore — go straight to the app
            showSuccessDialog(
              context,
              state.provider == 'google'
                  ? 'Welcome! Logged in with Google.\nYour account is ready 🎉'
                  : 'Welcome! Logged in with Apple.\nYour account is ready 🎉',
              goToApp,
            );
          } else if (state.provider == 'email_signup') {
            // New email account: must verify email in Gmail first
            showVerificationDialog(
              context,
              email: state.user.email,
              onVerified: goToApp,
            );
          } else {
            showSuccessDialog(
              context,
              'Welcome back! Successfully logged in.',
              goToApp,
            );
          }
        } else if (state is AuthEmailVerificationRequired) {
          // Login succeeded but email is not verified yet — show the verify popup
          showVerificationDialog(
            context,
            email: state.user.email,
            onVerified: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const TestSuccessScreen()),
              );
            },
          );
        } else if (state is AuthPasswordResetSent) {
          _showMessage(context, 'Password reset email sent!');
        } else if (state is AuthError) {
          _showMessage(context, state.message);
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
                    const AuthHeader(),
                    const SizedBox(height: 20),
                    AuthToggleTabs(
                      isSignUp: isSignUp,
                      onToggle: (val) {
                        setState(() {
                          isSignUp = val;
                          _formKey.currentState?.reset();
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    SocialLoginButtons(
                      onSocialLogin: (provider) {
                        debugPrint('[UI] social login tapped: $provider');
                        if (provider == 'Google') {
                          context.read<AuthBloc>().add(const AuthGoogleSignInRequested());
                        } else {
                          context.read<AuthBloc>().add(const AuthAppleSignInRequested());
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
                            children: const [
                              Text('Username ', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                              Text('Mandatory', style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _usernameController,
                            style: const TextStyle(color: AppColors.textPrimary),
                            decoration: const InputDecoration(
                              hintText: '@alex_morgan (auto-generated if empty)',
                              prefixIcon: Icon(Icons.alternate_email, color: AppColors.textSecondary),
                            ),
                            validator: (v) {
                              if (isSignUp && (v == null || v.trim().isEmpty)) {
                                return 'Please enter a username';
                              }
                              if (v != null && v.trim().isNotEmpty && v.trim().length < 3) {
                                return 'Username must be at least 3 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    // University / School Name Field (Only for Sign Up - Optional)
                    Visibility(
                      visible: isSignUp,
                      maintainState: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text('University / School Name', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                              Text('Mandatory', style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _universityController,
                            style: const TextStyle(color: AppColors.textPrimary),
                            decoration: const InputDecoration(
                              hintText: 'e.g. Stanford University',
                              prefixIcon: Icon(Icons.school_outlined, color: AppColors.textSecondary),
                            ),
                            validator: (v) => isSignUp && (v == null || v.trim().isEmpty) ? 'Please enter your university or school name' : null,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    // Email / Account Input Field
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isSignUp ? 'Email Address' : 'Email or Username / Account ID',
                            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          if (isSignUp)
                            const Row(
                              children: [
                                Text('Mandatory', style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: isSignUp ? 'alex@university.edu' : 'alex@university.edu or @username',
                        prefixIcon: const Icon(Icons.mail_outline, color: AppColors.textSecondary),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return isSignUp ? 'Please enter your university email' : 'Please enter your email or username';
                        }
                        if (isSignUp && !v.contains('@')) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text('Password', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('8+ chars & 1 symbol', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: '••••••••••••',
                        prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textSecondary),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: AppColors.textSecondary),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Please enter your password';
                        if (v.length < 8) return 'Password must be at least 8 characters';
                        if (!RegExp(r'[!@#\$&*~_\-+=]|\d').hasMatch(v)) return 'Password must contain at least 1 symbol or number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Educational Level Selector & Streak Banner & Terms (Only for Sign Up)
                    Visibility(
                      visible: isSignUp,
                      maintainState: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          EducationLevelGrid(
                            selectedLevel: _selectedEducationalLevel,
                            onSelected: (level) => setState(() => _selectedEducationalLevel = level),
                          ),


                          Row(
                            children: [
                              Checkbox(
                                value: _agreeToTerms,
                                activeColor: AppColors.primary,
                                onChanged: (v) => setState(() => _agreeToTerms = v ?? true),
                              ),
                              const Expanded(
                                child: Text(
                                  'I agree to the Terms of Service & Privacy Policy',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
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
                          if (_emailController.text.isEmpty) {
                            _showMessage(context, 'Please enter your email or username to reset password');
                            return;
                          }
                          context.read<AuthBloc>().add(
                                AuthPasswordResetRequested(email: _emailController.text),
                              );
                        },
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13, decoration: TextDecoration.underline),
                        ),
                      ),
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
