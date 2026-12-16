import 'package:equatable/equatable.dart';

class RecentBattleModel extends Equatable {
  final String id;
  final String opponentName;
  final String? opponentAvatarUrl;
  final String topicTag;
  final int myScore;
  final int opponentScore;
  final String? timeAgoKey;
  final String timeAgo;
  final int xpEarned;
  final int eloDelta;
  final bool isWin;

  const RecentBattleModel({
    required this.id,
    required this.opponentName,
    this.opponentAvatarUrl,
    required this.topicTag,
    required this.myScore,
    required this.opponentScore,
    this.timeAgoKey,
    required this.timeAgo,
    required this.xpEarned,
    required this.eloDelta,
    required this.isWin,
  });

  factory RecentBattleModel.fromMap(Map<String, dynamic> map) {
    return RecentBattleModel(
      id: map['id'] as String? ?? '',
      opponentName: map['opponentName'] as String? ?? 'Opponent',
      opponentAvatarUrl: map['opponentAvatarUrl'] as String?,
      topicTag: map['topicTag'] as String? ?? 'Quiz',
      myScore: (map['myScore'] as num?)?.toInt() ?? 0,
      opponentScore: (map['opponentScore'] as num?)?.toInt() ?? 0,
      timeAgoKey: map['timeAgoKey'] as String?,
      timeAgo: map['timeAgo'] as String? ?? '',
      xpEarned: (map['xpEarned'] as num?)?.toInt() ?? 0,
      eloDelta: (map['eloDelta'] as num?)?.toInt() ?? 0,
      isWin: map['isWin'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'opponentName': opponentName,
        'opponentAvatarUrl': opponentAvatarUrl,
        'topicTag': topicTag,
        'myScore': myScore,
        'opponentScore': opponentScore,
        'timeAgoKey': timeAgoKey,
        'timeAgo': timeAgo,
        'xpEarned': xpEarned,
        'eloDelta': eloDelta,
        'isWin': isWin,
      };

  @override
  List<Object?> get props => [
        id,
        opponentName,
        opponentAvatarUrl,
        topicTag,
        myScore,
        opponentScore,
        timeAgoKey,
        timeAgo,
        xpEarned,
        eloDelta,
        isWin,
      ];
}
