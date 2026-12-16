import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../models/daily_mission_model.dart';
import '../models/home_data_model.dart';
import '../models/recommended_quiz_model.dart';
import '../models/study_material_model.dart';
import '../models/user_stats_model.dart';

abstract class HomeRepository {
  Future<HomeDataModel> fetchHomeData();

  Future<HomeDataModel> completeMission({
    required HomeDataModel currentData,
    required String missionId,
  });
}

class MockHomeRepository implements HomeRepository {
  @override
  Future<HomeDataModel> fetchHomeData() async {
    return const HomeDataModel(
      stats: UserStatsModel(
        userName: 'Alex',
        streakDays: 7,
        nextMilestoneDays: 10,
        nextMilestoneXp: 200,
        totalXp: 2450,
        level: 14,
        rankTitleKey: LocaleKeys.rankScholar,
        streakShieldDays: 7,
        streakShieldMaxDays: AppConstants.streakShieldMaxDays,
        dailyQuestBoostXp: 150,
        dailyQuestBoostHours: 3,
      ),
      missions: [
        DailyMissionModel(
          id: 'm1',
          titleKey: LocaleKeys.mission1Title,
          title: 'Complete 1 Neuroscience quiz',
          type: MissionType.quiz,
          xpReward: 75,
          currentProgress: 1,
          targetProgress: 1,
          isCompleted: true,
        ),
        DailyMissionModel(
          id: 'm2',
          titleKey: LocaleKeys.mission2Title,
          title: 'Score 80%+ in a Friend Battle',
          type: MissionType.battle,
          xpReward: 50,
          currentProgress: 0,
          targetProgress: 1,
          isCompleted: false,
          hasActionButton: true,
        ),
        DailyMissionModel(
          id: 'm3',
          titleKey: LocaleKeys.mission3Title,
          title: 'Study for 20 minutes',
          type: MissionType.study,
          xpReward: 60,
          currentProgress: 15,
          targetProgress: 20,
          isCompleted: false,
          showProgressBar: true,
        ),
      ],
      materials: [
        StudyMaterialModel(
          id: 'mat1',
          fileType: StudyMaterialType.pdf,
          pageOrSlideCount: 24,
          titleKey: LocaleKeys.material1Title,
          title: 'Cognitive Psych Ch. 4',
          subtitleKey: LocaleKeys.material1Subtitle,
          subtitle: 'Memory encoding & neural pathways',
          masteryPercent: 94,
          quizzesReady: 18,
        ),
        StudyMaterialModel(
          id: 'mat2',
          fileType: StudyMaterialType.pptx,
          pageOrSlideCount: 42,
          titleKey: LocaleKeys.material2Title,
          title: 'Organic Chemistry Ch. 7',
          subtitleKey: LocaleKeys.material2Subtitle,
          subtitle: 'Nucleophilic addition & reactions',
          masteryPercent: 78,
          quizzesReady: 12,
        ),
      ],
      totalMaterialsCount: 8,
      recommendedQuizzes: [
        RecommendedQuizModel(
          id: 'q1',
          categoryKey: LocaleKeys.quiz1Category,
          category: 'NEUROSCIENCE',
          difficulty: QuizDifficulty.medium,
          titleKey: LocaleKeys.quiz1Title,
          title: 'Synaptic Plasticity & LTP Mechanisms',
          descriptionKey: LocaleKeys.quiz1Desc,
          description: 'Consolidate long-term potentiation...',
          durationMinutes: 5,
          questionCount: 10,
          xpReward: 120,
          isPrimaryCta: true,
          iconType: QuizIconType.neuro,
        ),
        RecommendedQuizModel(
          id: 'q2',
          categoryKey: LocaleKeys.quiz2Category,
          category: 'BIOCHEMISTRY',
          difficulty: QuizDifficulty.hard,
          titleKey: LocaleKeys.quiz2Title,
          title: 'Cellular Respiration: Krebs Cycle Drill',
          descriptionKey: LocaleKeys.quiz2Desc,
          description: 'High failure rate chapter. Recommended...',
          durationMinutes: 7,
          questionCount: 15,
          xpReward: 180,
          isPrimaryCta: false,
          iconType: QuizIconType.bio,
        ),
      ],
    );
  }

  @override
  Future<HomeDataModel> completeMission({
    required HomeDataModel currentData,
    required String missionId,
  }) async {
    var earnedXp = 0;
    final updatedMissions = currentData.missions.map((mission) {
      if (mission.id == missionId && !mission.isCompleted) {
        earnedXp = mission.xpReward;
        return mission.copyWith(
          currentProgress: mission.targetProgress,
          isCompleted: true,
          hasActionButton: false,
          showProgressBar: false,
        );
      }
      return mission;
    }).toList();

    return currentData.copyWith(
      missions: updatedMissions,
      stats: currentData.stats.copyWith(
        totalXp: currentData.stats.totalXp + earnedXp,
      ),
    );
  }
}
