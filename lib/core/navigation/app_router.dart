import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/arena/screens/battle_room_screen.dart';
import '../../features/assistant/presentation/screens/assistant_screen.dart';
import '../../features/assistant/presentation/screens/learning_path_screen.dart';
import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/library/data/models/library_material_model.dart';
import '../../features/library/presentation/ui/library_presenter.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/quiz/data/models/quiz_attempt_model.dart';
import '../../features/quiz/data/models/quiz_session_config.dart';
import '../../features/quiz/presentation/bloc/quiz_session_bloc.dart';
import '../../features/flashcard/data/models/flashcard_model.dart';
import '../../features/flashcard/presentation/screens/deck_detail_screen.dart';
import '../../features/flashcard/presentation/screens/flashcards_home_screen.dart';
import '../../features/flashcard/presentation/screens/generate_flashcards_screen.dart';
import '../../features/flashcard/presentation/screens/generate_summary_screen.dart';
import '../../features/flashcard/presentation/screens/manual_card_screen.dart';
import '../../features/flashcard/presentation/screens/study_screen.dart';
import '../../features/flashcard/presentation/screens/summaries_screen.dart';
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
  static const String profile = '/profile';
  static const String upload = '/upload';
  static const String librarySelect = '/library/select';
  static const String quiz = '/quiz';
  static const String allGeneratedQuizzes = '/quiz/all';
  static const String quizReview = '/quiz/review';
  static const String quizHistory = '/quiz/history';
  static const String revisionList = '/quiz/revision';
  static const String flashcards = '/flashcards';
  static const String flashcardDeck = '/flashcards/deck';
  static const String flashcardStudy = '/flashcards/study';
  static const String flashcardGenerate = '/flashcards/generate';
  static const String flashcardManual = '/flashcards/manual';
  static const String flashcardSummaries = '/flashcards/summaries';
  static const String flashcardSummaryGenerate = '/flashcards/summary/generate';
  static const String assistant = '/assistant';
  static const String learningPath = '/learning-path';
  static const String battleRoom = '/arena/battle-room';
}

class BattleRoomRouteArgs {
  final String battleId;
  const BattleRoomRouteArgs({required this.battleId});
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

  const QuizRouteArgs({this.quiz, this.initialConfig, this.attemptNumber = 1});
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

class FlashcardDeckRouteArgs {
  final String deckId;
  final String? deckTitle;
  const FlashcardDeckRouteArgs({required this.deckId, this.deckTitle});
}

class FlashcardStudyRouteArgs {
  /// Null deckId => cross-deck daily revision session.
  final String? deckId;
  final String? deckTitle;
  const FlashcardStudyRouteArgs({this.deckId, this.deckTitle});
}

class FlashcardGenerateRouteArgs {
  final String? initialDeckId;
  const FlashcardGenerateRouteArgs({this.initialDeckId});
}

class FlashcardManualRouteArgs {
  final String? deckId;
  final String? deckTitle;
  final FlashcardModel? card;
  const FlashcardManualRouteArgs({this.deckId, this.deckTitle, this.card});
}

/// Centralized navigation manager and route generator for the entire app.
abstract class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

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
          builder: (_) =>
              HomeScreen(initialTabIndex: args?.initialTabIndex ?? 0),
        );

      case AppRoutes.profile:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ProfileScreen(),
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
              ? BlocProvider.value(value: args.sessionBloc!, child: screen)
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

      case AppRoutes.flashcards:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const FlashcardsHomeScreen(),
        );

      case AppRoutes.flashcardDeck:
        final args = settings.arguments as FlashcardDeckRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => DeckDetailScreen(
            deckId: args?.deckId ?? '',
            deckTitle: args?.deckTitle,
          ),
        );

      case AppRoutes.flashcardStudy:
        final args = settings.arguments as FlashcardStudyRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              StudyScreen(deckId: args?.deckId, deckTitle: args?.deckTitle),
        );

      case AppRoutes.flashcardGenerate:
        final args = settings.arguments as FlashcardGenerateRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              GenerateFlashcardsScreen(initialDeckId: args?.initialDeckId),
        );

      case AppRoutes.flashcardManual:
        final args = settings.arguments as FlashcardManualRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ManualCardScreen(
            deckId: args?.deckId,
            deckTitle: args?.deckTitle,
            card: args?.card,
          ),
        );

      case AppRoutes.flashcardSummaries:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SummariesScreen(),
        );

      case AppRoutes.flashcardSummaryGenerate:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const GenerateSummaryScreen(),
        );

      case AppRoutes.assistant:
        final args = settings.arguments as AssistantRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => AssistantScreen(
            initialPrompt: args?.initialPrompt,
            chatId: args?.chatId,
          ),
        );

      case AppRoutes.learningPath:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LearningPathScreen(),
        );

      case AppRoutes.battleRoom:
        final args = settings.arguments as BattleRoomRouteArgs?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BattleRoomScreen(battleId: args?.battleId ?? ''),
        );

      default:
        debugPrint(
          '[NAV] Unknown route "${settings.name}", falling back to Home.',
        );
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
  static Future<void> goHome(BuildContext context, {int initialTabIndex = 0}) {
    debugPrint(
      '[NAV] goHome(tab=$initialTabIndex) -> clearing stack to ${AppRoutes.home}',
    );
    return Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: HomeRouteArgs(initialTabIndex: initialTabIndex),
    );
  }

  static Future<void> goToProfile(BuildContext context) {
    return goHome(context, initialTabIndex: 4);
  }

  /// Clears the navigation stack and navigates to [AuthScreen].
  static Future<void> goToAuth(BuildContext context) {
    debugPrint('[NAV] goToAuth -> clearing stack to ${AppRoutes.auth}');
    return Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamedAndRemoveUntil(AppRoutes.auth, (route) => false);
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
    return Navigator.of(context)
        .pushNamed<List<LibraryMaterialModel>?>(AppRoutes.librarySelect);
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
      return Navigator.of(context)
          .pushReplacementNamed(AppRoutes.quiz, arguments: args);
    }
    return Navigator.of(context).pushNamed(AppRoutes.quiz, arguments: args);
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

  static Future<void> goToFlashcards(BuildContext context) {
    debugPrint('[NAV] goToFlashcards');
    return Navigator.of(context).pushNamed(AppRoutes.flashcards);
  }

  static Future<void> goToDeckDetail(
    BuildContext context, {
    required String deckId,
    String? deckTitle,
  }) {
    return Navigator.of(context).pushNamed(
      AppRoutes.flashcardDeck,
      arguments: FlashcardDeckRouteArgs(deckId: deckId, deckTitle: deckTitle),
    );
  }

  static Future<void> goToStudy(
    BuildContext context, {
    String? deckId,
    String? deckTitle,
  }) {
    return Navigator.of(context).pushNamed(
      AppRoutes.flashcardStudy,
      arguments: FlashcardStudyRouteArgs(deckId: deckId, deckTitle: deckTitle),
    );
  }

  static Future<void> goToDailyRevision(BuildContext context) {
    return goToStudy(context);
  }

  static Future<void> goToGenerateFlashcards(
    BuildContext context, {
    String? initialDeckId,
  }) {
    return Navigator.of(context).pushNamed(
      AppRoutes.flashcardGenerate,
      arguments: FlashcardGenerateRouteArgs(initialDeckId: initialDeckId),
    );
  }

  static Future<void> goToManualCard(
    BuildContext context, {
    String? deckId,
    String? deckTitle,
    FlashcardModel? card,
  }) {
    return Navigator.of(context).pushNamed(
      AppRoutes.flashcardManual,
      arguments: FlashcardManualRouteArgs(
        deckId: deckId,
        deckTitle: deckTitle,
        card: card,
      ),
    );
  }

  static Future<void> goToSummaries(BuildContext context) {
    return Navigator.of(context).pushNamed(AppRoutes.flashcardSummaries);
  }

  static Future<void> goToGenerateSummary(BuildContext context) {
    return Navigator.of(context).pushNamed(AppRoutes.flashcardSummaryGenerate);
  }

  static Future<void> goToAssistant(
    BuildContext context, {
    String? initialPrompt,
    String? chatId,
  }) {
    debugPrint('[NAV] goToAssistant(chatId=$chatId)');
    return Navigator.of(context).pushNamed(
      AppRoutes.assistant,
      arguments: AssistantRouteArgs(
        initialPrompt: initialPrompt,
        chatId: chatId,
      ),
    );
  }

  static Future<void> goToLearningPath(BuildContext context) {
    debugPrint('[NAV] goToLearningPath');
    return Navigator.of(context).pushNamed(AppRoutes.learningPath);
  }

  static Future<void> goToBattleRoom(
    BuildContext context, {
    required String battleId,
  }) {
    debugPrint('[NAV] goToBattleRoom(battleId=$battleId)');
    return Navigator.of(context).pushNamed(
      AppRoutes.battleRoom,
      arguments: BattleRoomRouteArgs(battleId: battleId),
    );
  }
}
