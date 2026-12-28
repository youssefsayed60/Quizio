import 'package:equatable/equatable.dart';

import '../../../upload/data/models/quiz_config_model.dart';

sealed class CommunityEvent extends Equatable {
  const CommunityEvent();

  @override
  List<Object?> get props => [];
}

final class CommunityStarted extends CommunityEvent {
  const CommunityStarted();
}

final class CommunityRefreshed extends CommunityEvent {
  const CommunityRefreshed();
}

final class CommunitySearchChanged extends CommunityEvent {
  final String query;
  const CommunitySearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

final class CommunityDifficultyFilterChanged extends CommunityEvent {
  final QuizDifficulty? difficulty;
  const CommunityDifficultyFilterChanged(this.difficulty);

  @override
  List<Object?> get props => [difficulty];
}
