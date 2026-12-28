import 'package:equatable/equatable.dart';

class UserStatsModel extends Equatable {
  final String userName;
  final String? avatarUrl;
  final String academicTrack;
  final int streakDays;
  final int nextMilestoneDays;
  final int nextMilestoneXp;
  final int totalXp;
  final int level;
  final double levelProgress;
  final int testsCount;
  final double avgAccuracy;
  final String rankTitleKey;
  final int streakShieldDays;
  final int streakShieldMaxDays;
  final int dailyQuestBoostXp;
  final int dailyQuestBoostHours;
  final bool isNeuralSyncOptimal;
  final bool hasUnreadNotifications;
  final bool? isSchool;

  const UserStatsModel({
    required this.userName,
    this.avatarUrl,
    this.academicTrack = '',
    required this.streakDays,
    required this.nextMilestoneDays,
    required this.nextMilestoneXp,
    required this.totalXp,
    required this.level,
    this.levelProgress = 0.0,
    this.testsCount = 0,
    this.avgAccuracy = 0.0,
    required this.rankTitleKey,
    required this.streakShieldDays,
    required this.streakShieldMaxDays,
    required this.dailyQuestBoostXp,
    required this.dailyQuestBoostHours,
    this.isNeuralSyncOptimal = true,
    this.hasUnreadNotifications = false,
    this.isSchool,
  });

  double get streakShieldProgress => streakShieldMaxDays == 0
      ? 0
      : (streakShieldDays / streakShieldMaxDays).clamp(0.0, 1.0);

  UserStatsModel copyWith({
    String? userName,
    String? avatarUrl,
    String? academicTrack,
    int? streakDays,
    int? nextMilestoneDays,
    int? nextMilestoneXp,
    int? totalXp,
    int? level,
    double? levelProgress,
    int? testsCount,
    double? avgAccuracy,
    String? rankTitleKey,
    int? streakShieldDays,
    int? streakShieldMaxDays,
    int? dailyQuestBoostXp,
    int? dailyQuestBoostHours,
    bool? isNeuralSyncOptimal,
    bool? hasUnreadNotifications,
    bool? isSchool,
  }) {
    return UserStatsModel(
      userName: userName ?? this.userName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      academicTrack: academicTrack ?? this.academicTrack,
      streakDays: streakDays ?? this.streakDays,
      nextMilestoneDays: nextMilestoneDays ?? this.nextMilestoneDays,
      nextMilestoneXp: nextMilestoneXp ?? this.nextMilestoneXp,
      totalXp: totalXp ?? this.totalXp,
      level: level ?? this.level,
      levelProgress: levelProgress ?? this.levelProgress,
      testsCount: testsCount ?? this.testsCount,
      avgAccuracy: avgAccuracy ?? this.avgAccuracy,
      rankTitleKey: rankTitleKey ?? this.rankTitleKey,
      streakShieldDays: streakShieldDays ?? this.streakShieldDays,
      streakShieldMaxDays: streakShieldMaxDays ?? this.streakShieldMaxDays,
      dailyQuestBoostXp: dailyQuestBoostXp ?? this.dailyQuestBoostXp,
      dailyQuestBoostHours: dailyQuestBoostHours ?? this.dailyQuestBoostHours,
      isNeuralSyncOptimal: isNeuralSyncOptimal ?? this.isNeuralSyncOptimal,
      hasUnreadNotifications:
          hasUnreadNotifications ?? this.hasUnreadNotifications,
      isSchool: isSchool ?? this.isSchool,
    );
  }

  @override
  List<Object?> get props => [
        userName,
        avatarUrl,
        academicTrack,
        streakDays,
        nextMilestoneDays,
        nextMilestoneXp,
        totalXp,
        level,
        levelProgress,
        testsCount,
        avgAccuracy,
        rankTitleKey,
        streakShieldDays,
        streakShieldMaxDays,
        dailyQuestBoostXp,
        dailyQuestBoostHours,
        isNeuralSyncOptimal,
        hasUnreadNotifications,
        isSchool,
      ];
}
