import 'package:equatable/equatable.dart';

enum AchievementIconType { ai, duel, vault }

class AchievementModel extends Equatable {
  final String id;
  final String? titleKey;
  final String title;
  final String? subtitleKey;
  final String subtitle;
  final bool isUnlocked;
  final AchievementIconType iconType;

  const AchievementModel({
    required this.id,
    this.titleKey,
    required this.title,
    this.subtitleKey,
    required this.subtitle,
    required this.isUnlocked,
    required this.iconType,
  });

  factory AchievementModel.fromMap(Map<String, dynamic> map) {
    final typeRaw = (map['iconType'] as String? ?? '').toLowerCase();
    final iconType = switch (typeRaw) {
      'duel' => AchievementIconType.duel,
      'vault' => AchievementIconType.vault,
      _ => AchievementIconType.ai,
    };

    return AchievementModel(
      id: map['id'] as String? ?? '',
      titleKey: map['titleKey'] as String?,
      title: map['title'] as String? ?? '',
      subtitleKey: map['subtitleKey'] as String?,
      subtitle: map['subtitle'] as String? ?? '',
      isUnlocked: map['isUnlocked'] as bool? ?? false,
      iconType: iconType,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'titleKey': titleKey,
        'title': title,
        'subtitleKey': subtitleKey,
        'subtitle': subtitle,
        'isUnlocked': isUnlocked,
        'iconType': iconType.name,
      };

  @override
  List<Object?> get props => [
        id,
        titleKey,
        title,
        subtitleKey,
        subtitle,
        isUnlocked,
        iconType,
      ];
}
