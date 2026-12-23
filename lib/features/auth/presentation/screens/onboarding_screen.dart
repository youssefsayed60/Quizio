import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/onboarding/onboarding_top_bar.dart';
import '../widgets/onboarding/onboarding_step_1_card.dart';
import '../widgets/onboarding/onboarding_step_2_card.dart';
import '../widgets/onboarding/onboarding_step_3_card.dart';
import '../widgets/onboarding/onboarding_bottom_actions.dart';
import 'auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasCompletedOnboarding', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const AuthScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  void _onNext() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skip() {
    _completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = const [
      OnboardingStep1Card(),
      OnboardingStep2Card(),
      OnboardingStep3Card(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const OnboardingTopBar(),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      final pageValue = _pageController.hasClients
                          ? (_pageController.page ?? _currentPage.toDouble())
                          : _currentPage.toDouble();
                      final percentage = (pageValue - index).clamp(-1.0, 1.0);
                      final opacity = (1.0 - (percentage.abs() * 1.5)).clamp(0.0, 1.0);
                      final scale = 1.0 - (percentage.abs() * 0.15);
                      final translation = percentage * 150;

                      return Transform.translate(
                        offset: Offset(translation, 0.0),
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.center,
                          child: Opacity(
                            opacity: opacity,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: pages[index],
                  );
                },
              ),
            ),
            OnboardingBottomActions(
              currentPage: _currentPage,
              onNext: _onNext,
              onSkip: _skip,
            ),
          ],
        ),
      ),
    );
  }
}
