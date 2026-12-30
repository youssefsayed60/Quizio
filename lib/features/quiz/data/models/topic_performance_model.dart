import 'package:equatable/equatable.dart';

/// Aggregated per-topic accuracy used to improve future learning recommendations.
class TopicPerformanceModel extends Equatable {
  final String topic;
  final String knowledgeDomain;
  final int totalAnswered;
  final int correctCount;
  final int incorrectCount;
  final DateTime? lastMistakeAt;
  final DateTime lastUpdatedAt;

  const TopicPerformanceModel({
    required this.topic,
    required this.knowledgeDomain,
    required this.totalAnswered,
    required this.correctCount,
    required this.incorrectCount,
    this.lastMistakeAt,
    required this.lastUpdatedAt,
  });

  double get accuracy =>
      totalAnswered > 0 ? (correctCount / totalAnswered) * 100 : 100.0;

  double get failureRate =>
      totalAnswered > 0 ? (incorrectCount / totalAnswered) * 100 : 0.0;

  Map<String, dynamic> toMap() {
    return {
      'topic': topic,
      'knowledgeDomain': knowledgeDomain,
      'totalAnswered': totalAnswered,
      'correctCount': correctCount,
      'incorrectCount': incorrectCount,
      'accuracy': accuracy,
      if (lastMistakeAt != null)
        'lastMistakeAt': lastMistakeAt!.toIso8601String(),
      'lastUpdatedAt': lastUpdatedAt.toIso8601String(),
    };
  }

  factory TopicPerformanceModel.fromMap(Map<String, dynamic> map) {
    return TopicPerformanceModel(
      topic: map['topic'] as String? ?? 'General',
      knowledgeDomain: map['knowledgeDomain'] as String? ?? 'General',
      totalAnswered: (map['totalAnswered'] as num?)?.toInt() ?? 0,
      correctCount: (map['correctCount'] as num?)?.toInt() ?? 0,
      incorrectCount: (map['incorrectCount'] as num?)?.toInt() ?? 0,
      lastMistakeAt: map['lastMistakeAt'] != null
          ? DateTime.tryParse(map['lastMistakeAt'].toString())
          : null,
      lastUpdatedAt: map['lastUpdatedAt'] != null
          ? (DateTime.tryParse(map['lastUpdatedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        topic,
        knowledgeDomain,
        totalAnswered,
        correctCount,
        incorrectCount,
        lastMistakeAt,
        lastUpdatedAt,
      ];
}
