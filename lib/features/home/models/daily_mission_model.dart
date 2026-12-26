import 'package:equatable/equatable.dart';

enum MissionType { quiz, battle, study, revision }

class DailyMissionModel extends Equatable {
  final String id;
  final String? titleKey;
  final String title;
  final MissionType type;
  final int xpReward;
  final int currentProgress;
  final int targetProgress;
  final bool isCompleted;
  final bool hasActionButton;
  final bool showProgressBar;

  const DailyMissionModel({
    required this.id,
    this.titleKey,
    required this.title,
    required this.type,
    required this.xpReward,
    required this.currentProgress,
    required this.targetProgress,
    required this.isCompleted,
    this.hasActionButton = false,
    this.showProgressBar = false,
  });

  double get progress => targetProgress == 0
      ? 0
      : (currentProgress / targetProgress).clamp(0.0, 1.0);

  DailyMissionModel copyWith({
    String? id,
    String? titleKey,
    String? title,
    MissionType? type,
    int? xpReward,
    int? currentProgress,
    int? targetProgress,
    bool? isCompleted,
    bool? hasActionButton,
    bool? showProgressBar,
  }) {
    return DailyMissionModel(
      id: id ?? this.id,
      titleKey: titleKey ?? this.titleKey,
      title: title ?? this.title,
      type: type ?? this.type,
      xpReward: xpReward ?? this.xpReward,
      currentProgress: currentProgress ?? this.currentProgress,
      targetProgress: targetProgress ?? this.targetProgress,
      isCompleted: isCompleted ?? this.isCompleted,
      hasActionButton: hasActionButton ?? this.hasActionButton,
      showProgressBar: showProgressBar ?? this.showProgressBar,
    );
  }

  @override
  List<Object?> get props => [
        id,
        titleKey,
        title,
        type,
        xpReward,
        currentProgress,
        targetProgress,
        isCompleted,
        hasActionButton,
        showProgressBar,
      ];
}
