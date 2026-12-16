import 'package:equatable/equatable.dart';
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

  const HomeDataModel({
    required this.stats,
    required this.missions,
    required this.materials,
    required this.totalMaterialsCount,
    required this.recommendedQuizzes,
  });

  int get completedMissionsCount =>
      missions.where((mission) => mission.isCompleted).length;

  HomeDataModel copyWith({
    UserStatsModel? stats,
    List<DailyMissionModel>? missions,
    List<StudyMaterialModel>? materials,
    int? totalMaterialsCount,
    List<RecommendedQuizModel>? recommendedQuizzes,
  }) {
    return HomeDataModel(
      stats: stats ?? this.stats,
      missions: missions ?? this.missions,
      materials: materials ?? this.materials,
      totalMaterialsCount: totalMaterialsCount ?? this.totalMaterialsCount,
      recommendedQuizzes: recommendedQuizzes ?? this.recommendedQuizzes,
    );
  }

  @override
  List<Object?> get props => [
        stats,
        missions,
        materials,
        totalMaterialsCount,
        recommendedQuizzes,
      ];
}
