import 'package:equatable/equatable.dart';
import '../../quiz/data/models/quiz_attempt_model.dart';
import '../../quiz/data/models/revision_question_model.dart';
import 'daily_mission_model.dart';
import 'recommended_quiz_model.dart';
import 'study_material_model.dart';
import 'user_stats_model.dart';

class HomeDataModel extends Equatable {
  final UserStatsModel stats;
  final List<DailyMissionModel> missions;
  final List<StudyMaterialModel> materials;
  final int totalMaterialsCount;
  final List<RecommendedQuizModel> recommendedQuizzes;
  final List<QuizAttemptModel> recentActivities;
  final List<RevisionQuestionModel> upcomingReviews;

  const HomeDataModel({
    required this.stats,
    required this.missions,
    required this.materials,
    required this.totalMaterialsCount,
    required this.recommendedQuizzes,
    this.recentActivities = const [],
    this.upcomingReviews = const [],
  });

  int get completedMissionsCount =>
      missions.where((mission) => mission.isCompleted).length;

  bool get allDailyGoalsCompleted =>
      missions.isNotEmpty && completedMissionsCount == missions.length;

  double get dailyGoalsProgress => missions.isEmpty
      ? 0.0
      : (missions.fold<double>(0.0, (sum, m) => sum + m.progress) /
              missions.length)
          .clamp(0.0, 1.0);

  HomeDataModel copyWith({
    UserStatsModel? stats,
    List<DailyMissionModel>? missions,
    List<StudyMaterialModel>? materials,
    int? totalMaterialsCount,
    List<RecommendedQuizModel>? recommendedQuizzes,
    List<QuizAttemptModel>? recentActivities,
    List<RevisionQuestionModel>? upcomingReviews,
  }) {
    return HomeDataModel(
      stats: stats ?? this.stats,
      missions: missions ?? this.missions,
      materials: materials ?? this.materials,
      totalMaterialsCount: totalMaterialsCount ?? this.totalMaterialsCount,
      recommendedQuizzes: recommendedQuizzes ?? this.recommendedQuizzes,
      recentActivities: recentActivities ?? this.recentActivities,
      upcomingReviews: upcomingReviews ?? this.upcomingReviews,
    );
  }

  @override
  List<Object?> get props => [
        stats,
        missions,
        materials,
        totalMaterialsCount,
        recommendedQuizzes,
        recentActivities,
        upcomingReviews,
      ];
}
