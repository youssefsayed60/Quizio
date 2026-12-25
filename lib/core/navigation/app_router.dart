import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/library/data/models/library_material_model.dart';
import '../../features/library/presentation/ui/library_presenter.dart';
import '../../features/quiz/data/models/quiz_attempt_model.dart';
import '../../features/quiz/data/models/quiz_session_config.dart';
import '../../features/quiz/presentation/bloc/quiz_session_bloc.dart';
import '../../features/quiz/presentation/screens/all_generated_quizzes_screen.dart';
import '../../features/quiz/presentation/screens/quiz_history_screen.dart';
import '../../features/quiz/presentation/screens/quiz_review_screen.dart';
import '../../features/quiz/presentation/screens/revision_list_screen.dart';
import '../../features/quiz/screens/quiz_screen.dart';
import '../../features/upload/data/models/generated_quiz_model.dart';
import '../../features/upload/presentation/UI/upload_presenter.dart';

/// Named route constants for Quizio.
abstract class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String upload = '/upload';
  static const String librarySelect = '/library/select';
  static const String quiz = '/quiz';
  static const String allGeneratedQuizzes = '/quiz/all';
  static const String quizReview = '/quiz/review';
  static const String quizHistory = '/quiz/history';
  static const String revisionList = '/quiz/revision';
}

class HomeRouteArgs {
  final int initialTabIndex;
  const HomeRouteArgs({this.initialTabIndex = 0});
}

class UploadRouteArgs {
  final bool showBackButton;
  final int? currentNavIndex;
  final List<LibraryMaterialModel>? initialLibraryMaterials;

  const UploadRouteArgs({
    this.showBackButton = true,
    this.currentNavIndex,
    this.initialLibraryMaterials,
  });
}

class QuizRouteArgs {
  final GeneratedQuizModel? quiz;
  final QuizSessionConfig? initialConfig;
  final int attemptNumber;

  const QuizRouteArgs({
    this.quiz,
    this.initialConfig,
    this.attemptNumber = 1,
  });
}

class QuizReviewRouteArgs {
  final QuizAttemptModel attempt;
  final QuizReviewFilter initialFilter;
  final QuizSessionBloc? sessionBloc;

  const QuizReviewRouteArgs({
    required this.attempt,
    this.initialFilter = QuizReviewFilter.all,
    this.sessionBloc,
  });
}

/// Centralized navigation manager and route generator for the entire app.
abstract class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    debugPrint('[NAV] onGenerateRoute -> ${settings.name}');

    switch (settings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );

      case AppRoutes.onboarding:
        return _fadeRoute(settings, const OnboardingScreen());

      case AppRoutes.auth:
        return _fadeRoute(settings, const AuthScreen());

      case AppRoutes.forgotPassword:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ForgotPasswordScreen(),
        );

      case AppRoutes.home:
        final args = settings.arguments as HomeRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => HomeScreen(
            initialTabIndex: args?.initialTabIndex ?? 0,
          ),
        );

      case AppRoutes.upload:
        final args = settings.arguments as UploadRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => UploadPresenter(
            showBackButton: args?.showBackButton ?? true,
            currentNavIndex: args?.currentNavIndex,
            initialLibraryMaterials: args?.initialLibraryMaterials,
          ),
        );

      case AppRoutes.librarySelect:
        return MaterialPageRoute<List<LibraryMaterialModel>?>(
          settings: settings,
          builder: (_) => const LibraryPresenter(selectionMode: true),
        );

      case AppRoutes.quiz:
        final args = settings.arguments as QuizRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => QuizScreen(
            quiz: args?.quiz,
            initialConfig: args?.initialConfig,
            attemptNumber: args?.attemptNumber ?? 1,
          ),
        );

      case AppRoutes.quizReview:
        final args = settings.arguments as QuizReviewRouteArgs;
        final screen = QuizReviewScreen(
          attempt: args.attempt,
          initialFilter: args.initialFilter,
        );
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => args.sessionBloc != null
              ? BlocProvider.value(
                  value: args.sessionBloc!,
                  child: screen,
                )
              : screen,
        );

      case AppRoutes.quizHistory:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const QuizHistoryScreen(),
        );

      case AppRoutes.allGeneratedQuizzes:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AllGeneratedQuizzesScreen(),
        );

      case AppRoutes.revisionList:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const RevisionListScreen(),
        );

      default:
        debugPrint('[NAV] Unknown route "${settings.name}", falling back to Home.');
        return MaterialPageRoute<void>(
          settings: const RouteSettings(name: AppRoutes.home),
          builder: (_) => const HomeScreen(),
        );
    }
  }

  static PageRouteBuilder<void> _fadeRoute(
    RouteSettings settings,
    Widget page,
  ) {
    return PageRouteBuilder<void>(
      settings: settings,
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 500),
    );
  }

  /// Clears the navigation stack and lands directly on [HomeScreen].
  static Future<void> goHome(
    BuildContext context, {
    int initialTabIndex = 0,
  }) {
    debugPrint('[NAV] goHome(tab=$initialTabIndex) -> clearing stack to ${AppRoutes.home}');
    return Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: HomeRouteArgs(initialTabIndex: initialTabIndex),
    );
  }

  /// Clears the navigation stack and navigates to [AuthScreen].
  static Future<void> goToAuth(BuildContext context) {
    debugPrint('[NAV] goToAuth -> clearing stack to ${AppRoutes.auth}');
    return Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      AppRoutes.auth,
      (route) => false,
    );
  }

  static Future<void> goToUpload(
    BuildContext context, {
    bool showBackButton = true,
    int? currentNavIndex,
    List<LibraryMaterialModel>? initialLibraryMaterials,
  }) {
    debugPrint(
      '[NAV] goToUpload(libraryMaterials=${initialLibraryMaterials?.length ?? 0})',
    );
    return Navigator.of(context).pushNamed(
      AppRoutes.upload,
      arguments: UploadRouteArgs(
        showBackButton: showBackButton,
        currentNavIndex: currentNavIndex,
        initialLibraryMaterials: initialLibraryMaterials,
      ),
    );
  }

  static Future<List<LibraryMaterialModel>?> goToLibrarySelection(
    BuildContext context,
  ) {
    debugPrint('[NAV] goToLibrarySelection');
    return Navigator.of(context).pushNamed<List<LibraryMaterialModel>?>(
      AppRoutes.librarySelect,
    );
  }

  static Future<void> goToQuiz(
    BuildContext context, {
    GeneratedQuizModel? quiz,
    QuizSessionConfig? initialConfig,
    int attemptNumber = 1,
    bool replace = false,
  }) {
    debugPrint(
      '[NAV] goToQuiz(quiz="${quiz?.title ?? 'HUB'}", attempt=#$attemptNumber, replace=$replace)',
    );
    final args = QuizRouteArgs(
      quiz: quiz,
      initialConfig: initialConfig,
      attemptNumber: attemptNumber,
    );
    if (replace) {
      return Navigator.of(context).pushReplacementNamed(
        AppRoutes.quiz,
        arguments: args,
      );
    }
    return Navigator.of(context).pushNamed(
      AppRoutes.quiz,
      arguments: args,
    );
  }

  static Future<void> goToQuizReview(
    BuildContext context, {
    required QuizAttemptModel attempt,
    QuizReviewFilter initialFilter = QuizReviewFilter.all,
    QuizSessionBloc? sessionBloc,
  }) {
    debugPrint(
      '[NAV] goToQuizReview(attemptId=${attempt.id}, filter=${initialFilter.name})',
    );
    return Navigator.of(context).pushNamed(
      AppRoutes.quizReview,
      arguments: QuizReviewRouteArgs(
        attempt: attempt,
        initialFilter: initialFilter,
        sessionBloc: sessionBloc,
      ),
    );
  }

  static Future<void> goToQuizHistory(BuildContext context) {
    debugPrint('[NAV] goToQuizHistory');
    return Navigator.of(context).pushNamed(AppRoutes.quizHistory);
  }

  static Future<void> goToAllGeneratedQuizzes(BuildContext context) {
    debugPrint('[NAV] goToAllGeneratedQuizzes');
    return Navigator.of(context).pushNamed(AppRoutes.allGeneratedQuizzes);
  }

  static Future<void> goToRevisionList(BuildContext context) {
    debugPrint('[NAV] goToRevisionList');
    return Navigator.of(context).pushNamed(AppRoutes.revisionList);
  }
}
