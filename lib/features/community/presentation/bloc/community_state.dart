import 'package:equatable/equatable.dart';

import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/community_models.dart';

enum CommunityStatus { initial, loading, loaded, error }

class CommunityState extends Equatable {
  final CommunityStatus status;
  final UserCommunityProfile? profile;
  final List<CommunityQuizItem> quizzes;
  final bool isProfileIncomplete;
  final String searchQuery;
  final QuizDifficulty? selectedDifficulty;
  final String? errorMessage;

  const CommunityState({
    this.status = CommunityStatus.initial,
    this.profile,
    this.quizzes = const [],
    this.isProfileIncomplete = false,
    this.searchQuery = '',
    this.selectedDifficulty,
    this.errorMessage,
  });

  List<CommunityQuizItem> get filteredQuizzes {
    final q = searchQuery.trim().toLowerCase();
    return quizzes.where((item) {
      final matchesQuery = q.isEmpty ||
          item.quiz.title.toLowerCase().contains(q) ||
          item.quiz.knowledgeDomain.toLowerCase().contains(q) ||
          item.ownerName.toLowerCase().contains(q);
      final matchesDiff = selectedDifficulty == null ||
          item.quiz.config.difficulty == selectedDifficulty;
      return matchesQuery && matchesDiff;
    }).toList();
  }

  int get uniqueCreatorsCount =>
      quizzes.map((e) => e.quiz.userId).where((id) => id.isNotEmpty).toSet().length;

  CommunityState copyWith({
    CommunityStatus? status,
    UserCommunityProfile? profile,
    List<CommunityQuizItem>? quizzes,
    bool? isProfileIncomplete,
    String? searchQuery,
    QuizDifficulty? selectedDifficulty,
    bool clearDifficultyFilter = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CommunityState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      quizzes: quizzes ?? this.quizzes,
      isProfileIncomplete: isProfileIncomplete ?? this.isProfileIncomplete,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedDifficulty: clearDifficultyFilter
          ? null
          : (selectedDifficulty ?? this.selectedDifficulty),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        profile,
        quizzes,
        isProfileIncomplete,
        searchQuery,
        selectedDifficulty,
        errorMessage,
      ];
}
