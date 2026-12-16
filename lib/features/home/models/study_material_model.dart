import 'package:equatable/equatable.dart';

enum StudyMaterialType { pdf, pptx }

class StudyMaterialModel extends Equatable {
  final String id;
  final StudyMaterialType fileType;
  final int pageOrSlideCount;
  final String? titleKey;
  final String title;
  final String? subtitleKey;
  final String subtitle;
  final int masteryPercent;
  final int quizzesReady;

  const StudyMaterialModel({
    required this.id,
    required this.fileType,
    required this.pageOrSlideCount,
    this.titleKey,
    required this.title,
    this.subtitleKey,
    required this.subtitle,
    required this.masteryPercent,
    required this.quizzesReady,
  });

  double get masteryProgress => (masteryPercent / 100).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [
        id,
        fileType,
        pageOrSlideCount,
        titleKey,
        title,
        subtitleKey,
        subtitle,
        masteryPercent,
        quizzesReady,
      ];
}
