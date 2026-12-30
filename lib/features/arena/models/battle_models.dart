import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';
import '../../../core/supabase/supabase_db.dart';
import '../../../core/localization/locale_keys.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../../upload/data/models/quiz_config_model.dart';

enum BattleStatus {
  waiting,
  countdown,
  inProgress,
  completed,
  cancelled,
  expired;

  String get value => switch (this) {
        BattleStatus.waiting => 'waiting',
        BattleStatus.countdown => 'countdown',
        BattleStatus.inProgress => 'in_progress',
        BattleStatus.completed => 'completed',
        BattleStatus.cancelled => 'cancelled',
        BattleStatus.expired => 'expired',
      };

  String get label => switch (this) {
        BattleStatus.waiting => 'Waiting',
        BattleStatus.countdown => 'Starting',
        BattleStatus.inProgress => 'Live',
        BattleStatus.completed => 'Finished',
        BattleStatus.cancelled => 'Cancelled',
        BattleStatus.expired => 'Expired',
      };

  static BattleStatus fromString(String? raw) {
    return switch (raw) {
      'waiting' => BattleStatus.waiting,
      'countdown' => BattleStatus.countdown,
      'in_progress' => BattleStatus.inProgress,
      'completed' => BattleStatus.completed,
      'cancelled' => BattleStatus.cancelled,
      'expired' => BattleStatus.expired,
      _ => BattleStatus.waiting,
    };
  }
}

enum BattleOutcome { win, loss, draw }

enum BattleScoringMode {
  steal,
  independent;

  String get value => switch (this) {
        BattleScoringMode.steal => 'steal',
        BattleScoringMode.independent => 'independent',
      };

  String get label => switch (this) {
        BattleScoringMode.steal => LocaleKeys.modeSteal.tr(),
        BattleScoringMode.independent => LocaleKeys.modeIndependent.tr(),
      };

  String get description => switch (this) {
        BattleScoringMode.steal => LocaleKeys.modeStealDesc.tr(),
        BattleScoringMode.independent =>
          LocaleKeys.modeIndependentDesc.tr(),
      };

  static BattleScoringMode fromString(String? raw) {
    return switch (raw) {
      'steal' => BattleScoringMode.steal,
      _ => BattleScoringMode.independent,
    };
  }
}

class BattleAnswerRecord extends Equatable {
  final int questionIndex;
  final int? selectedOptionIndex;
  final bool isCorrect;
  final bool isUnanswered;
  final int pointsEarned;
  final int elapsedMs;
  final DateTime answeredAt;

  const BattleAnswerRecord({
    required this.questionIndex,
    this.selectedOptionIndex,
    required this.isCorrect,
    this.isUnanswered = false,
    required this.pointsEarned,
    required this.elapsedMs,
    required this.answeredAt,
  });

  factory BattleAnswerRecord.fromMap(
    Map<String, dynamic> map, {
    int fallbackIndex = 0,
  }) {
    return BattleAnswerRecord(
      questionIndex:
          (map['questionIndex'] as num?)?.toInt() ?? fallbackIndex,
      selectedOptionIndex: (map['selectedOptionIndex'] as num?)?.toInt(),
      isCorrect: map['isCorrect'] as bool? ?? false,
      isUnanswered: map['isUnanswered'] as bool? ?? false,
      pointsEarned: (map['pointsEarned'] as num?)?.toInt() ?? 0,
      elapsedMs: (map['elapsedMs'] as num?)?.toInt() ?? 0,
      answeredAt: _parseTimestamp(map['answeredAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'questionIndex': questionIndex,
        'selectedOptionIndex': selectedOptionIndex,
        'isCorrect': isCorrect,
        'isUnanswered': isUnanswered,
        'pointsEarned': pointsEarned,
        'elapsedMs': elapsedMs,
        'answeredAt': answeredAt.toUtc().toIso8601String(),
      };

  @override
  List<Object?> get props => [
        questionIndex,
        selectedOptionIndex,
        isCorrect,
        isUnanswered,
        pointsEarned,
        elapsedMs,
        answeredAt,
      ];
}

class BattleRoomModel extends Equatable {
  final String id;
  final String roomCode;
  final String inviteLink;
  final String hostUid;
  final String hostName;
  final String hostPhotoUrl;
  final int hostLevel;
  final String? guestUid;
  final String? guestName;
  final String? guestPhotoUrl;
  final int? guestLevel;
  final List<String> participantIds;
  final String category;
  final QuizDifficulty difficulty;
  final int questionCount;
  final int questionTimeLimitSeconds;
  final bool isPrivate;
  final List<String> allowedGuestUids;
  final BattleScoringMode scoringMode;
  final BattleStatus status;
  final List<QuizQuestionModel> questions;
  final int currentQuestionIndex;
  final DateTime? countdownStartAt;
  final DateTime? startedAt;
  final DateTime? questionStartedAt;
  final DateTime? completedAt;
  final DateTime expiresAt;
  final DateTime createdAt;
  final Map<int, BattleAnswerRecord> hostAnswers;
  final Map<int, BattleAnswerRecord> guestAnswers;
  final int hostScore;
  final int guestScore;
  final int hostCorrectCount;
  final int guestCorrectCount;
  final String? winnerUid;
  final bool isDraw;
  final List<String> resultsRecordedForUids;

  const BattleRoomModel({
    required this.id,
    required this.roomCode,
    required this.inviteLink,
    required this.hostUid,
    required this.hostName,
    this.hostPhotoUrl = '',
    this.hostLevel = 1,
    this.guestUid,
    this.guestName,
    this.guestPhotoUrl,
    this.guestLevel,
    this.participantIds = const [],
    required this.category,
    required this.difficulty,
    required this.questionCount,
    this.questionTimeLimitSeconds = 20,
    this.isPrivate = false,
    this.allowedGuestUids = const [],
    this.scoringMode = BattleScoringMode.independent,
    required this.status,
    required this.questions,
    this.currentQuestionIndex = 0,
    this.countdownStartAt,
    this.startedAt,
    this.questionStartedAt,
    this.completedAt,
    required this.expiresAt,
    required this.createdAt,
    this.hostAnswers = const {},
    this.guestAnswers = const {},
    this.hostScore = 0,
    this.guestScore = 0,
    this.hostCorrectCount = 0,
    this.guestCorrectCount = 0,
    this.winnerUid,
    this.isDraw = false,
    this.resultsRecordedForUids = const [],
  });

  bool get hasGuest => guestUid != null && guestUid!.isNotEmpty;

  bool get isExpired =>
      status == BattleStatus.expired ||
      (status == BattleStatus.waiting && DateTime.now().isAfter(expiresAt));

  Duration get battleDuration {
    if (startedAt == null || completedAt == null) return Duration.zero;
    final diff = completedAt!.difference(startedAt!);
    return diff.isNegative ? Duration.zero : diff;
  }

  BattleOutcome outcomeFor(String uid) {
    if (isDraw || winnerUid == null) return BattleOutcome.draw;
    return winnerUid == uid ? BattleOutcome.win : BattleOutcome.loss;
  }

  factory BattleRoomModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawQuestions = map['questions'] as List<dynamic>? ?? const [];
    final difficulty = QuizDifficulty.fromString(map['difficulty'] as String?);
    final questions = <QuizQuestionModel>[];
    for (var i = 0; i < rawQuestions.length; i++) {
      final qMap = (rawQuestions[i] as Map).cast<String, dynamic>();
      questions.add(
        QuizQuestionModel.fromMap(
          qMap,
          fallbackId: 'bq_${i + 1}',
          fallbackDifficulty: difficulty,
        ),
      );
    }

    final hostAnsMap = _parseAnswersMap(map['hostAnswers']);
    final guestAnsMap = _parseAnswersMap(map['guestAnswers']);

    return BattleRoomModel(
      id: (map['id'] as String?)?.isNotEmpty == true
          ? map['id'] as String
          : (docId ?? ''),
      roomCode: map['roomCode'] as String? ?? '',
      inviteLink: map['inviteLink'] as String? ?? '',
      hostUid: map['hostUid'] as String? ?? '',
      hostName: map['hostName'] as String? ?? 'Host',
      hostPhotoUrl: _cleanPhotoUrl(map['hostPhotoUrl']),
      hostLevel: (map['hostLevel'] as num?)?.toInt() ?? 1,
      guestUid: map['guestUid'] as String?,
      guestName: map['guestName'] as String?,
      guestPhotoUrl: _cleanPhotoUrl(map['guestPhotoUrl']),
      guestLevel: (map['guestLevel'] as num?)?.toInt(),
      participantIds: (map['participantIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      category: map['category'] as String? ?? 'General',
      difficulty: difficulty,
      questionCount:
          (map['questionCount'] as num?)?.toInt() ?? questions.length,
      questionTimeLimitSeconds:
          (map['questionTimeLimitSeconds'] as num?)?.toInt() ?? 20,
      isPrivate: map['isPrivate'] as bool? ?? false,
      allowedGuestUids: (map['allowedGuestUids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      scoringMode:
          BattleScoringMode.fromString(map['scoringMode'] as String?),
      status: BattleStatus.fromString(map['status'] as String?),
      questions: questions,
      currentQuestionIndex:
          (map['currentQuestionIndex'] as num?)?.toInt() ?? 0,
      countdownStartAt: _parseTimestamp(map['countdownStartAt']),
      startedAt: _parseTimestamp(map['startedAt']),
      questionStartedAt: _parseTimestamp(map['questionStartedAt']),
      completedAt: _parseTimestamp(map['completedAt']),
      expiresAt: _parseTimestamp(map['expiresAt']) ??
          DateTime.now().add(const Duration(minutes: 30)),
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now(),
      hostAnswers: hostAnsMap,
      guestAnswers: guestAnsMap,
      hostScore: (map['hostScore'] as num?)?.toInt() ?? 0,
      guestScore: (map['guestScore'] as num?)?.toInt() ?? 0,
      hostCorrectCount: (map['hostCorrectCount'] as num?)?.toInt() ?? 0,
      guestCorrectCount: (map['guestCorrectCount'] as num?)?.toInt() ?? 0,
      winnerUid: map['winnerUid'] as String?,
      isDraw: map['isDraw'] as bool? ?? false,
      resultsRecordedForUids:
          (map['resultsRecordedForUids'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'roomCode': roomCode,
        'inviteLink': inviteLink,
        'hostUid': hostUid,
        'hostName': hostName,
        'hostPhotoUrl': hostPhotoUrl,
        'hostLevel': hostLevel,
        'guestUid': guestUid,
        'guestName': guestName,
        'guestPhotoUrl': guestPhotoUrl,
        'guestLevel': guestLevel,
        'participantIds': participantIds,
        'category': category,
        'difficulty': difficulty.value,
        'questionCount': questionCount,
        'questionTimeLimitSeconds': questionTimeLimitSeconds,
        'isPrivate': isPrivate,
        'allowedGuestUids': allowedGuestUids,
        'scoringMode': scoringMode.value,
        'status': status.value,
        'questions': questions.map((q) => q.toMap()).toList(),
        'currentQuestionIndex': currentQuestionIndex,
        if (countdownStartAt != null)
          'countdownStartAt': countdownStartAt!.toUtc().toIso8601String(),
        if (startedAt != null)
          'startedAt': startedAt!.toUtc().toIso8601String(),
        if (questionStartedAt != null)
          'questionStartedAt': questionStartedAt!.toUtc().toIso8601String(),
        if (completedAt != null)
          'completedAt': completedAt!.toUtc().toIso8601String(),
        'expiresAt': expiresAt.toUtc().toIso8601String(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'hostAnswers': hostAnswers.map(
          (k, v) => MapEntry('$k', v.toMap()),
        ),
        'guestAnswers': guestAnswers.map(
          (k, v) => MapEntry('$k', v.toMap()),
        ),
        'hostScore': hostScore,
        'guestScore': guestScore,
        'hostCorrectCount': hostCorrectCount,
        'guestCorrectCount': guestCorrectCount,
        'winnerUid': winnerUid,
        'isDraw': isDraw,
        'resultsRecordedForUids': resultsRecordedForUids,
      };

  static Map<int, BattleAnswerRecord> _parseAnswersMap(dynamic raw) {
    if (raw is! Map) return const {};
    final out = <int, BattleAnswerRecord>{};
    raw.forEach((key, value) {
      final idx = int.tryParse(key.toString());
      if (idx != null && value is Map) {
        out[idx] = BattleAnswerRecord.fromMap(
          value.cast<String, dynamic>(),
          fallbackIndex: idx,
        );
      }
    });
    return out;
  }

  @override
  List<Object?> get props => [
        id,
        roomCode,
        hostUid,
        guestUid,
        status,
        currentQuestionIndex,
        hostScore,
        guestScore,
        hostCorrectCount,
        guestCorrectCount,
        hostAnswers,
        guestAnswers,
        scoringMode,
        winnerUid,
        isDraw,
      ];
}

class ArenaPlayerModel extends Equatable {
  final String uid;
  final String displayName;
  final String username;
  final String photoUrl;
  final int level;
  final String academicTrack;
  final int totalXp;
  final int testsCount;
  final double avgAccuracy;
  final int battlesPlayed;
  final int battlesWon;

  const ArenaPlayerModel({
    required this.uid,
    required this.displayName,
    required this.username,
    this.photoUrl = '',
    this.level = 1,
    this.academicTrack = '',
    this.totalXp = 0,
    this.testsCount = 0,
    this.avgAccuracy = 0.0,
    this.battlesPlayed = 0,
    this.battlesWon = 0,
  });

  factory ArenaPlayerModel.fromUserMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    final name = (map['displayName'] as String?)?.trim().isNotEmpty == true
        ? (map['displayName'] as String).trim()
        : ((map['name'] as String?)?.trim().isNotEmpty == true
            ? (map['name'] as String).trim()
            : ((map['username'] as String?)?.trim() ?? 'Player'));
    return ArenaPlayerModel(
      uid: (map['uid'] as String?)?.isNotEmpty == true
          ? map['uid'] as String
          : (docId ?? ''),
      displayName: name,
      username: (map['username'] as String? ?? '').trim(),
      photoUrl: _cleanPhotoUrl(map['photoUrl']),
      level: (map['level'] as num?)?.toInt() ?? 1,
      academicTrack: (map['academicTrack'] as String? ?? '').trim(),
      totalXp: (map['totalXp'] as num?)?.toInt() ??
          (map['xp'] as num?)?.toInt() ??
          0,
      testsCount: (map['testsCount'] as num?)?.toInt() ?? 0,
      avgAccuracy: (map['avgAccuracy'] as num?)?.toDouble() ?? 0.0,
      battlesPlayed: (map['battlesPlayed'] as num?)?.toInt() ?? 0,
      battlesWon: (map['battlesWon'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toFriendMap() => {
        'uid': uid,
        'displayName': displayName,
        'username': username,
        'photoUrl': photoUrl,
        'level': level,
        'academicTrack': academicTrack,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };

  @override
  List<Object?> get props => [
        uid,
        displayName,
        username,
        photoUrl,
        level,
        academicTrack,
        totalXp,
        battlesPlayed,
        battlesWon,
      ];
}

enum FriendRequestDirection { incoming, outgoing }

class FriendRequestModel extends Equatable {
  final String otherUid;
  final String otherName;
  final String otherUsername;
  final String otherPhotoUrl;
  final int otherLevel;
  final FriendRequestDirection direction;
  final DateTime createdAt;

  const FriendRequestModel({
    required this.otherUid,
    required this.otherName,
    required this.otherUsername,
    this.otherPhotoUrl = '',
    this.otherLevel = 1,
    required this.direction,
    required this.createdAt,
  });

  factory FriendRequestModel.fromMap(
    Map<String, dynamic> map, {
    required String docId,
  }) {
    final isIncoming = map['direction'] == 'incoming';
    return FriendRequestModel(
      otherUid: docId,
      otherName: (isIncoming ? map['fromName'] : map['toName']) as String? ??
          'Player',
      otherUsername:
          (isIncoming ? map['fromUsername'] : map['toUsername']) as String? ??
              '',
      otherPhotoUrl: _cleanPhotoUrl(
        isIncoming ? map['fromPhotoUrl'] : map['toPhotoUrl'],
      ),
      otherLevel:
          ((isIncoming ? map['fromLevel'] : map['toLevel']) as num?)?.toInt() ??
              1,
      direction: isIncoming
          ? FriendRequestDirection.incoming
          : FriendRequestDirection.outgoing,
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [otherUid, otherName, direction, createdAt];
}

class BattleInvitationModel extends Equatable {
  final String id;
  final String battleId;
  final String roomCode;
  final String inviteLink;
  final String inviterUid;
  final String inviterName;
  final String inviterPhotoUrl;
  final int inviterLevel;
  final String inviteeUid;
  final String inviteeName;
  final String category;
  final QuizDifficulty difficulty;
  final int questionCount;
  final String status;
  final DateTime createdAt;
  final DateTime expiresAt;

  const BattleInvitationModel({
    required this.id,
    required this.battleId,
    required this.roomCode,
    required this.inviteLink,
    required this.inviterUid,
    required this.inviterName,
    this.inviterPhotoUrl = '',
    this.inviterLevel = 1,
    required this.inviteeUid,
    required this.inviteeName,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  bool get isExpired =>
      status == 'expired' || DateTime.now().isAfter(expiresAt);

  bool get isPending => status == 'pending' && !isExpired;

  factory BattleInvitationModel.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return BattleInvitationModel(
      id: (map['id'] as String?)?.isNotEmpty == true
          ? map['id'] as String
          : (docId ?? ''),
      battleId: map['battleId'] as String? ?? '',
      roomCode: map['roomCode'] as String? ?? '',
      inviteLink: map['inviteLink'] as String? ?? '',
      inviterUid: map['inviterUid'] as String? ?? '',
      inviterName: map['inviterName'] as String? ?? 'Player',
      inviterPhotoUrl: _cleanPhotoUrl(map['inviterPhotoUrl']),
      inviterLevel: (map['inviterLevel'] as num?)?.toInt() ?? 1,
      inviteeUid: map['inviteeUid'] as String? ?? '',
      inviteeName: map['inviteeName'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      questionCount: (map['questionCount'] as num?)?.toInt() ?? 5,
      status: map['status'] as String? ?? 'pending',
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now(),
      expiresAt: _parseTimestamp(map['expiresAt']) ??
          DateTime.now().add(const Duration(minutes: 30)),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'battleId': battleId,
        'roomCode': roomCode,
        'inviteLink': inviteLink,
        'inviterUid': inviterUid,
        'inviterName': inviterName,
        'inviterPhotoUrl': inviterPhotoUrl,
        'inviterLevel': inviterLevel,
        'inviteeUid': inviteeUid,
        'inviteeName': inviteeName,
        'category': category,
        'difficulty': difficulty.value,
        'questionCount': questionCount,
        'status': status,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  @override
  List<Object?> get props => [id, battleId, roomCode, status, expiresAt];
}

class ArenaNotificationModel extends Equatable {
  final String id;
  final String title;
  final String body;
  final String type;
  final String? battleId;
  final bool isRead;
  final DateTime createdAt;
  final String? inviterName;
  final String? inviterUsername;
  final String? category;
  final String? difficulty;
  final String? roomCode;
  final String? actorName;

  const ArenaNotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.battleId,
    this.isRead = false,
    required this.createdAt,
    this.inviterName,
    this.inviterUsername,
    this.category,
    this.difficulty,
    this.roomCode,
    this.actorName,
  });

  factory ArenaNotificationModel.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return ArenaNotificationModel(
      id: (map['id'] as String?)?.isNotEmpty == true
          ? map['id'] as String
          : (docId ?? ''),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: map['type'] as String? ?? 'info',
      battleId: map['battleId'] as String?,
      isRead: map['isRead'] as bool? ?? false,
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now(),
      inviterName: map['inviterName'] as String?,
      inviterUsername: map['inviterUsername'] as String?,
      category: map['category'] as String?,
      difficulty: map['difficulty'] as String?,
      roomCode: map['roomCode'] as String?,
      actorName: map['actorName'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [id, title, body, type, battleId, isRead, inviterName];
}

String _cleanPhotoUrl(dynamic raw) {
  final value = (raw as String? ?? '').trim();
  return value.startsWith('http') ? value : '';
}

DateTime? _parseTimestamp(dynamic raw) {
  return SupabaseDb.parseDateTime(raw);
}

extension QuizDifficultyLocalized on QuizDifficulty {
  String get localizedLabel => switch (this) {
        QuizDifficulty.easy => LocaleKeys.uploadRigorEasy.tr(),
        QuizDifficulty.medium => LocaleKeys.uploadRigorMedium.tr(),
        QuizDifficulty.hard => LocaleKeys.uploadRigorHard.tr(),
      };
}
