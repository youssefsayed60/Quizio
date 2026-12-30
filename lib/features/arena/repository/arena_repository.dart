import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:uuid/uuid.dart';

import '../../../core/supabase/supabase_db.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/utils/Gemini/gemini_service.dart';
import '../../../core/utils/notifications/FCM_service.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../../upload/data/models/quiz_config_model.dart';
import '../models/battle_models.dart';

abstract class ArenaRepository {
  String? get currentUid;

  Future<ArenaPlayerModel> getCurrentPlayer();

  Future<BattleRoomModel> createBattleRoom({
    required String category,
    required QuizDifficulty difficulty,
    int questionCount = 5,
    int timeLimitSeconds = 20,
    bool isPrivate = false,
    BattleScoringMode scoringMode = BattleScoringMode.independent,
    ArenaPlayerModel? invitedFriend,
  });

  Future<BattleRoomModel> createBattleRoomWithCustomQuiz({
    required String category,
    required QuizDifficulty difficulty,
    required List<QuizQuestionModel> questions,
    int questionCount = 5,
    int timeLimitSeconds = 20,
    bool isPrivate = false,
    BattleScoringMode scoringMode = BattleScoringMode.independent,
    ArenaPlayerModel? invitedFriend,
  });

  String parseRoomCode(String rawInput);

  Future<BattleRoomModel> validateRoomByCodeOrLink(String rawInput);

  Future<BattleRoomModel> joinBattleRoom(String battleId);

  Stream<List<BattleRoomModel>> watchPublicRooms();

  Future<void> cleanupExpiredRooms();

  Stream<BattleRoomModel?> watchMyOpenRoom();

  Future<void> deleteBattleRoom(String battleId);

  Future<BattleRoomModel> quickMatch({
    String category = 'General Knowledge',
    QuizDifficulty difficulty = QuizDifficulty.medium,
  });

  Stream<BattleRoomModel?> watchBattle(String battleId);

  Future<void> startBattleIfReady(String battleId);

  Future<void> submitAnswer({
    required String battleId,
    required int questionIndex,
    required int selectedOptionIndex,
  });

  Future<void> advanceQuestionOnTimeout({
    required String battleId,
    required int questionIndex,
  });

  Future<void> cancelBattle(String battleId);

  Future<int> recordBattleResultIfNeeded(String battleId);

  Future<List<BattleRoomModel>> fetchBattleHistory({int limit = 30});

  // Friends & Player Search
  Future<List<ArenaPlayerModel>> searchPlayers(String query);

  Stream<List<ArenaPlayerModel>> watchFriends();

  Stream<List<FriendRequestModel>> watchFriendRequests();

  Future<void> sendFriendRequest(ArenaPlayerModel target);

  Future<void> acceptFriendRequest(FriendRequestModel request);

  Future<void> rejectOrCancelFriendRequest(String otherUid);

  Future<void> removeFriend(String friendUid);

  // Battle Invitations & Notifications
  Stream<List<BattleInvitationModel>> watchPendingInvitations();

  Stream<List<ArenaNotificationModel>> watchNotifications();

  Future<void> sendBattleInvitation({
    required BattleRoomModel battle,
    required ArenaPlayerModel friend,
  });

  Future<BattleRoomModel?> respondToInvitation({
    required BattleInvitationModel invitation,
    required bool accept,
  });

  Future<void> markNotificationsRead();

  Future<void> expireStaleInvitations();
}

class SupabaseArenaRepository implements ArenaRepository {
  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;
  final Uuid _uuid;

  SupabaseArenaRepository({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
    Uuid? uuid,
  })  : _injectedAuth = auth,
        _injectedSupabase = supabase,
        _uuid = uuid ?? const Uuid();

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<ArenaPlayerModel> getCurrentPlayer() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception(LocaleKeys.errSignInArena.tr());
    }
    final row = await _db
        .from(SupabaseTables.users)
        .select()
        .eq('id', user.uid)
        .maybeSingle();
    if (row != null) {
      return ArenaPlayerModel.fromUserMap(
        SupabaseDb.userRowToCamelMap(row),
        docId: user.uid,
      );
    }
    return ArenaPlayerModel(
      uid: user.uid,
      displayName:
          user.displayName ?? user.email?.split('@').first ?? 'Player',
      username: user.email?.split('@').first ?? 'player',
      photoUrl: user.photoURL ?? '',
    );
  }

  @override
  Future<BattleRoomModel> createBattleRoom({
    required String category,
    required QuizDifficulty difficulty,
    int questionCount = 5,
    int timeLimitSeconds = 20,
    bool isPrivate = false,
    BattleScoringMode scoringMode = BattleScoringMode.independent,
    ArenaPlayerModel? invitedFriend,
  }) async {
    final host = await getCurrentPlayer();
    final battleId = _uuid.v4();
    final roomCode = _generateRoomCode();
    final inviteLink = 'quizio://arena/join?code=$roomCode';

    final questions = await _generateOrSelectQuestions(
      category: category,
      difficulty: difficulty,
      count: questionCount,
    );

    final now = DateTime.now();
    final room = BattleRoomModel(
      id: battleId,
      roomCode: roomCode,
      inviteLink: inviteLink,
      hostUid: host.uid,
      hostName: host.displayName,
      hostPhotoUrl: host.photoUrl,
      hostLevel: host.level,
      participantIds: [host.uid],
      category: category,
      difficulty: difficulty,
      questionCount: questions.length,
      questionTimeLimitSeconds: timeLimitSeconds,
      isPrivate: isPrivate,
      scoringMode: scoringMode,
      allowedGuestUids: invitedFriend != null && isPrivate
          ? [invitedFriend.uid]
          : const [],
      status: BattleStatus.waiting,
      questions: questions,
      expiresAt: now.add(const Duration(minutes: 30)),
      createdAt: now,
    );

    await _db
        .from(SupabaseTables.battles)
        .insert(SupabaseDb.battleCamelToRow(room.toMap()));

    if (invitedFriend != null) {
      await sendBattleInvitation(battle: room, friend: invitedFriend);
    }

    return room;
  }

  @override
  Future<BattleRoomModel> createBattleRoomWithCustomQuiz({
    required String category,
    required QuizDifficulty difficulty,
    required List<QuizQuestionModel> questions,
    int questionCount = 5,
    int timeLimitSeconds = 20,
    bool isPrivate = false,
    BattleScoringMode scoringMode = BattleScoringMode.independent,
    ArenaPlayerModel? invitedFriend,
  }) async {
    final host = await getCurrentPlayer();
    final battleId = _uuid.v4();
    final roomCode = _generateRoomCode();
    final inviteLink = 'quizio://arena/join?code=$roomCode';

    final now = DateTime.now();
    final room = BattleRoomModel(
      id: battleId,
      roomCode: roomCode,
      inviteLink: inviteLink,
      hostUid: host.uid,
      hostName: host.displayName,
      hostPhotoUrl: host.photoUrl,
      hostLevel: host.level,
      participantIds: [host.uid],
      category: category,
      difficulty: difficulty,
      questionCount: questions.length,
      questionTimeLimitSeconds: timeLimitSeconds,
      isPrivate: isPrivate,
      scoringMode: scoringMode,
      allowedGuestUids: invitedFriend != null && isPrivate
          ? [invitedFriend.uid]
          : const [],
      status: BattleStatus.waiting,
      questions: questions,
      expiresAt: now.add(const Duration(minutes: 30)),
      createdAt: now,
    );

    await _db
        .from(SupabaseTables.battles)
        .insert(SupabaseDb.battleCamelToRow(room.toMap()));

    if (invitedFriend != null) {
      await sendBattleInvitation(battle: room, friend: invitedFriend);
    }

    return room;
  }

  @override
  String parseRoomCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('code')) {
      return (uri.queryParameters['code'] ?? '').trim().toUpperCase();
    }
    return trimmed.toUpperCase();
  }

  @override
  Future<BattleRoomModel> validateRoomByCodeOrLink(String rawInput) async {
    final uid = currentUid;
    if (uid == null) {
      throw Exception(LocaleKeys.errSignInJoin.tr());
    }

    final code = parseRoomCode(rawInput);
    if (code.length < 4) {
      throw Exception(LocaleKeys.invalidRoomCode.tr());
    }

    final row = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('room_code', code)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (row == null) {
      throw Exception('Invalid room code or invitation link.');
    }

    final room = BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(row),
      docId: row['id']?.toString(),
    );

    if (room.status == BattleStatus.cancelled || room.isExpired) {
      if (room.isExpired) {
        await _db.from(SupabaseTables.battles).delete().eq('id', room.id);
      }
      throw Exception(LocaleKeys.roomExpired.tr());
    }

    if (room.status == BattleStatus.completed) {
      throw Exception(LocaleKeys.errBattleEnded.tr());
    }

    if (room.hasGuest && room.guestUid != uid && room.hostUid != uid) {
      throw Exception(LocaleKeys.roomFull.tr());
    }

    if (room.isPrivate &&
        room.hostUid != uid &&
        room.allowedGuestUids.isNotEmpty &&
        !room.allowedGuestUids.contains(uid)) {
      throw Exception(LocaleKeys.errPrivateBattle.tr());
    }

    return room;
  }

  @override
  Future<BattleRoomModel> joinBattleRoom(String battleId) async {
    final guest = await getCurrentPlayer();

    final row = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('id', battleId)
        .maybeSingle();
    if (row == null) {
      throw Exception('Battle room not found.');
    }

    final room = BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(row),
      docId: row['id']?.toString(),
    );
    if (room.isExpired) {
      await _db.from(SupabaseTables.battles).delete().eq('id', battleId);
      throw Exception('This battle room has expired.');
    }
    if (room.status == BattleStatus.cancelled) {
      throw Exception('This battle room has expired or been cancelled.');
    }
    if (room.hostUid == guest.uid || room.guestUid == guest.uid) {
      return room;
    }
    if (room.hasGuest) {
      throw Exception('This battle room is already full.');
    }
    if (room.isPrivate &&
        room.allowedGuestUids.isNotEmpty &&
        !room.allowedGuestUids.contains(guest.uid)) {
      throw Exception('This is a private battle. You are not invited.');
    }

    final now = DateTime.now();
    final startTime = now.add(const Duration(seconds: 3));
    final updatedParticipants = {...room.participantIds, guest.uid}.toList();

    final updatedRow = await _db
        .from(SupabaseTables.battles)
        .update({
          'guest_uid': guest.uid,
          'guest_name': guest.displayName,
          'guest_photo_url': guest.photoUrl,
          'guest_level': guest.level,
          'participant_ids': updatedParticipants,
          'status': BattleStatus.countdown.value,
          'countdown_start_at': now.toUtc().toIso8601String(),
          'started_at': startTime.toUtc().toIso8601String(),
          'question_started_at': startTime.toUtc().toIso8601String(),
        })
        .eq('id', battleId)
        .eq('status', BattleStatus.waiting.value)
        .isFilter('guest_uid', null)
        .select()
        .maybeSingle();

    if (updatedRow == null) {
      throw Exception('This battle room is already full or unavailable.');
    }

    return BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(updatedRow),
      docId: updatedRow['id']?.toString(),
    );
  }

  @override
  Stream<List<BattleRoomModel>> watchPublicRooms() {
    final uid = currentUid;
    return _db
        .from(SupabaseTables.battles)
        .stream(primaryKey: ['id'])
        .eq('status', BattleStatus.waiting.value)
        .map((rows) {
      final rooms = rows
          .map(
            (r) => BattleRoomModel.fromMap(
              SupabaseDb.battleRowToCamelMap(r),
              docId: r['id']?.toString(),
            ),
          )
          .where((room) =>
              !room.isPrivate &&
              !room.hasGuest &&
              !room.isExpired &&
              room.hostUid != uid &&
              !room.participantIds.contains(uid))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return rooms.take(50).toList();
    });
  }

  @override
  Future<void> cleanupExpiredRooms() async {
    try {
      final rows = await _db
          .from(SupabaseTables.battles)
          .select()
          .inFilter('status', [
            BattleStatus.waiting.value,
            BattleStatus.expired.value,
          ])
          .limit(100);

      final staleIds = (rows as List)
          .cast<Map<String, dynamic>>()
          .map(
            (r) => BattleRoomModel.fromMap(
              SupabaseDb.battleRowToCamelMap(r),
              docId: r['id']?.toString(),
            ),
          )
          .where((room) => room.isExpired)
          .map((room) => room.id)
          .toList();

      if (staleIds.isEmpty) return;

      await _db
          .from(SupabaseTables.battles)
          .delete()
          .inFilter('id', staleIds);
      debugPrint('[ARENA] Deleted ${staleIds.length} expired room(s).');
    } catch (e) {
      debugPrint('[ARENA] cleanupExpiredRooms error: $e');
    }
  }

  @override
  Stream<BattleRoomModel?> watchMyOpenRoom() {
    final uid = currentUid;
    if (uid == null) return Stream.value(null);
    return _db
        .from(SupabaseTables.battles)
        .stream(primaryKey: ['id'])
        .eq('host_uid', uid)
        .map((rows) {
      BattleRoomModel? latest;
      for (final row in rows) {
        final room = BattleRoomModel.fromMap(
          SupabaseDb.battleRowToCamelMap(row),
          docId: row['id']?.toString(),
        );
        if (room.status != BattleStatus.waiting || room.isExpired) continue;
        if (latest == null || room.createdAt.isAfter(latest.createdAt)) {
          latest = room;
        }
      }
      return latest;
    });
  }

  @override
  Future<void> deleteBattleRoom(String battleId) async {
    final row = await _db
        .from(SupabaseTables.battles)
        .select('status')
        .eq('id', battleId)
        .maybeSingle();
    if (row == null) return;
    if (row['status'] != BattleStatus.waiting.value) {
      throw Exception('Only waiting rooms can be closed.');
    }
    await _db.from(SupabaseTables.battles).delete().eq('id', battleId);
  }

  @override
  Future<BattleRoomModel> quickMatch({
    String category = 'General Knowledge',
    QuizDifficulty difficulty = QuizDifficulty.medium,
  }) async {
    final uid = currentUid;
    if (uid == null) {
      throw Exception(LocaleKeys.errSignInQuickMatch.tr());
    }

    final rows = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('status', BattleStatus.waiting.value)
        .eq('is_private', false)
        .limit(10);

    for (final row in (rows as List).cast<Map<String, dynamic>>()) {
      final room = BattleRoomModel.fromMap(
        SupabaseDb.battleRowToCamelMap(row),
        docId: row['id']?.toString(),
      );
      if (!room.isExpired && !room.hasGuest && room.hostUid != uid) {
        return joinBattleRoom(room.id);
      }
    }

    return createBattleRoom(
      category: category,
      difficulty: difficulty,
      questionCount: 5,
      timeLimitSeconds: 20,
      isPrivate: false,
    );
  }

  @override
  Stream<BattleRoomModel?> watchBattle(String battleId) {
    return _db
        .from(SupabaseTables.battles)
        .stream(primaryKey: ['id'])
        .eq('id', battleId)
        .map((rows) {
      if (rows.isEmpty) return null;
      return BattleRoomModel.fromMap(
        SupabaseDb.battleRowToCamelMap(rows.first),
        docId: rows.first['id']?.toString(),
      );
    });
  }

  @override
  Future<void> startBattleIfReady(String battleId) async {
    final row = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('id', battleId)
        .maybeSingle();
    if (row == null) return;
    final room = BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(row),
      docId: row['id']?.toString(),
    );
    if (room.status != BattleStatus.countdown) return;
    final now = DateTime.now();
    final startAt = room.startedAt ?? now;
    if (now.isBefore(startAt)) return;

    await _db
        .from(SupabaseTables.battles)
        .update({
          'status': BattleStatus.inProgress.value,
          'question_started_at': now.toUtc().toIso8601String(),
        })
        .eq('id', battleId)
        .eq('status', BattleStatus.countdown.value);
  }

  @override
  Future<void> submitAnswer({
    required String battleId,
    required int questionIndex,
    required int selectedOptionIndex,
  }) async {
    final uid = currentUid;
    if (uid == null) return;

    final row = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('id', battleId)
        .maybeSingle();
    if (row == null) return;

    final room = BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(row),
      docId: row['id']?.toString(),
    );
    if (room.status != BattleStatus.inProgress) return;
    if (room.currentQuestionIndex != questionIndex) return;
    if (questionIndex < 0 || questionIndex >= room.questions.length) return;

    final isHost = room.hostUid == uid;
    final isGuest = room.guestUid == uid;
    if (!isHost && !isGuest) return;

    final existingMap = isHost ? room.hostAnswers : room.guestAnswers;
    if (existingMap.containsKey(questionIndex)) return;

    final now = DateTime.now();
    final qStart = room.questionStartedAt ?? now;
    final elapsedMs = now.difference(qStart).inMilliseconds.clamp(0, 600000);
    final limitMs = room.questionTimeLimitSeconds * 1000;
    if (elapsedMs > limitMs + 2000) return;

    final question = room.questions[questionIndex];
    final isCorrect = question.correctOptionIndex == selectedOptionIndex;
    final remainingRatio = ((limitMs - elapsedMs) / limitMs).clamp(0.0, 1.0);
    final speedPoints = 100 + (remainingRatio * 50).round();
    final points = isCorrect ? speedPoints : 0;

    final record = BattleAnswerRecord(
      questionIndex: questionIndex,
      selectedOptionIndex: selectedOptionIndex,
      isCorrect: isCorrect,
      pointsEarned: points,
      elapsedMs: elapsedMs,
      answeredAt: now,
    );

    final updatedHostAnswers = Map<int, BattleAnswerRecord>.from(room.hostAnswers);
    final updatedGuestAnswers =
        Map<int, BattleAnswerRecord>.from(room.guestAnswers);
    if (isHost) {
      updatedHostAnswers[questionIndex] = record;
    } else {
      updatedGuestAnswers[questionIndex] = record;
    }

    var nextHostScore = room.hostScore;
    var nextGuestScore = room.guestScore;
    var nextHostCorrect = room.hostCorrectCount;
    var nextGuestCorrect = room.guestCorrectCount;
    var questionResolved = false;

    if (room.scoringMode == BattleScoringMode.steal) {
      questionResolved = true;
      if (isCorrect) {
        if (isHost) {
          nextHostScore += points;
          nextHostCorrect += 1;
        } else {
          nextGuestScore += points;
          nextGuestCorrect += 1;
        }
      } else {
        final opponentUid = isHost ? room.guestUid : room.hostUid;
        if (opponentUid != null) {
          if (isHost) {
            nextGuestScore += speedPoints;
          } else {
            nextHostScore += speedPoints;
          }
        }
      }
    } else {
      if (isHost) {
        nextHostScore += points;
        if (isCorrect) nextHostCorrect += 1;
      } else {
        nextGuestScore += points;
        if (isCorrect) nextGuestCorrect += 1;
      }
      questionResolved = updatedHostAnswers.containsKey(questionIndex) &&
          updatedGuestAnswers.containsKey(questionIndex);
    }

    final updates = <String, dynamic>{
      if (isHost)
        'host_answers': updatedHostAnswers.map(
          (k, v) => MapEntry('$k', v.toMap()),
        ),
      if (isGuest)
        'guest_answers': updatedGuestAnswers.map(
          (k, v) => MapEntry('$k', v.toMap()),
        ),
      'host_score': nextHostScore,
      'guest_score': nextGuestScore,
      'host_correct_count': nextHostCorrect,
      'guest_correct_count': nextGuestCorrect,
    };

    if (questionResolved) {
      _applyNextStepUpdates(
        updates: updates,
        room: room,
        currentIndex: questionIndex,
        hostScore: nextHostScore,
        guestScore: nextGuestScore,
        now: now,
      );
    }

    await _db
        .from(SupabaseTables.battles)
        .update(updates)
        .eq('id', battleId)
        .eq('status', BattleStatus.inProgress.value)
        .eq('current_question_index', questionIndex);
  }

  @override
  Future<void> advanceQuestionOnTimeout({
    required String battleId,
    required int questionIndex,
  }) async {
    final row = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('id', battleId)
        .maybeSingle();
    if (row == null) return;

    final room = BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(row),
      docId: row['id']?.toString(),
    );
    if (room.status != BattleStatus.inProgress) return;
    if (room.currentQuestionIndex != questionIndex) return;

    final now = DateTime.now();
    final qStart = room.questionStartedAt ?? now;
    if (now.difference(qStart).inSeconds < room.questionTimeLimitSeconds) {
      return;
    }

    final updatedHostAnswers = Map<int, BattleAnswerRecord>.from(room.hostAnswers);
    final updatedGuestAnswers =
        Map<int, BattleAnswerRecord>.from(room.guestAnswers);
    final updates = <String, dynamic>{};

    if (!updatedHostAnswers.containsKey(questionIndex)) {
      updatedHostAnswers[questionIndex] = BattleAnswerRecord(
        questionIndex: questionIndex,
        isCorrect: false,
        isUnanswered: true,
        pointsEarned: 0,
        elapsedMs: room.questionTimeLimitSeconds * 1000,
        answeredAt: now,
      );
      updates['host_answers'] = updatedHostAnswers.map(
        (k, v) => MapEntry('$k', v.toMap()),
      );
    }
    if (room.hasGuest && !updatedGuestAnswers.containsKey(questionIndex)) {
      updatedGuestAnswers[questionIndex] = BattleAnswerRecord(
        questionIndex: questionIndex,
        isCorrect: false,
        isUnanswered: true,
        pointsEarned: 0,
        elapsedMs: room.questionTimeLimitSeconds * 1000,
        answeredAt: now,
      );
      updates['guest_answers'] = updatedGuestAnswers.map(
        (k, v) => MapEntry('$k', v.toMap()),
      );
    }

    _applyNextStepUpdates(
      updates: updates,
      room: room,
      currentIndex: questionIndex,
      hostScore: room.hostScore,
      guestScore: room.guestScore,
      now: now,
    );

    await _db
        .from(SupabaseTables.battles)
        .update(updates)
        .eq('id', battleId)
        .eq('status', BattleStatus.inProgress.value)
        .eq('current_question_index', questionIndex);
  }

  void _applyNextStepUpdates({
    required Map<String, dynamic> updates,
    required BattleRoomModel room,
    required int currentIndex,
    required int hostScore,
    required int guestScore,
    required DateTime now,
  }) {
    if (currentIndex + 1 < room.questions.length) {
      updates['current_question_index'] = currentIndex + 1;
      updates['question_started_at'] = now.toUtc().toIso8601String();
    } else {
      final isDraw = hostScore == guestScore;
      final winnerUid = isDraw
          ? null
          : (hostScore > guestScore ? room.hostUid : room.guestUid);
      updates['status'] = BattleStatus.completed.value;
      updates['completed_at'] = now.toUtc().toIso8601String();
      updates['is_draw'] = isDraw;
      updates['winner_uid'] = winnerUid;
    }
  }

  @override
  Future<void> cancelBattle(String battleId) async {
    await _db
        .from(SupabaseTables.battles)
        .update({'status': BattleStatus.cancelled.value})
        .eq('id', battleId);
  }

  @override
  Future<int> recordBattleResultIfNeeded(String battleId) async {
    final uid = currentUid;
    if (uid == null) return 0;

    final battleRow = await _db
        .from(SupabaseTables.battles)
        .select()
        .eq('id', battleId)
        .maybeSingle();
    if (battleRow == null) return 0;

    final room = BattleRoomModel.fromMap(
      SupabaseDb.battleRowToCamelMap(battleRow),
      docId: battleRow['id']?.toString(),
    );
    if (room.status != BattleStatus.completed) return 0;
    if (room.resultsRecordedForUids.contains(uid)) return 0;

    final isHost = room.hostUid == uid;
    final myScore = isHost ? room.hostScore : room.guestScore;
    final oppScore = isHost ? room.guestScore : room.hostScore;
    final oppName = isHost ? (room.guestName ?? 'Opponent') : room.hostName;
    final oppPhoto = isHost ? (room.guestPhotoUrl ?? '') : room.hostPhotoUrl;

    final outcome = room.outcomeFor(uid);
    final baseXp = switch (outcome) {
      BattleOutcome.win => 150,
      BattleOutcome.draw => 75,
      BattleOutcome.loss => 40,
    };
    final xpEarned = baseXp + (myScore ~/ 10);

    final nextRecorded = {...room.resultsRecordedForUids, uid}.toList();
    await _db
        .from(SupabaseTables.battles)
        .update({'results_recorded_for_uids': nextRecorded})
        .eq('id', battleId);

    final userRow = await _db
        .from(SupabaseTables.users)
        .select()
        .eq('id', uid)
        .maybeSingle();
    final userData = userRow != null
        ? SupabaseDb.userRowToCamelMap(userRow)
        : const <String, dynamic>{};

    final prevXp = (userData['totalXp'] as num?)?.toInt() ??
        (userData['xp'] as num?)?.toInt() ??
        0;
    final nextXp = prevXp + xpEarned;
    final nextLevel = (nextXp ~/ 250) + 1;
    final nextLevelProgress = ((nextXp % 250) / 250.0).clamp(0.0, 1.0);

    final prevPlayed = (userData['battlesPlayed'] as num?)?.toInt() ?? 0;
    final prevWon = (userData['battlesWon'] as num?)?.toInt() ?? 0;
    final prevDrawn = (userData['battlesDrawn'] as num?)?.toInt() ?? 0;
    final prevLost = (userData['battlesLost'] as num?)?.toInt() ?? 0;

    await _db.from(SupabaseTables.users).upsert({
      'id': uid,
      'total_xp': nextXp,
      'xp': nextXp,
      'level': nextLevel,
      'level_progress': nextLevelProgress,
      'battles_played': prevPlayed + 1,
      'battles_won': prevWon + (outcome == BattleOutcome.win ? 1 : 0),
      'battles_drawn': prevDrawn + (outcome == BattleOutcome.draw ? 1 : 0),
      'battles_lost': prevLost + (outcome == BattleOutcome.loss ? 1 : 0),
    }, onConflict: 'id');

    await _db.from(SupabaseTables.recentBattles).upsert({
      'user_id': uid,
      'battle_id': battleId,
      'opponent_name': oppName,
      'opponent_avatar_url': oppPhoto,
      'topic_tag': room.category,
      'my_score': myScore,
      'opponent_score': oppScore,
      'time_ago': 'Just now',
      'xp_earned': xpEarned,
      'elo_delta': outcome == BattleOutcome.win
          ? 18
          : (outcome == BattleOutcome.draw ? 0 : -10),
      'is_win': outcome == BattleOutcome.win,
      'is_draw': outcome == BattleOutcome.draw,
      'completed_at':
          (room.completedAt ?? DateTime.now()).toUtc().toIso8601String(),
    }, onConflict: 'user_id,battle_id');

    return xpEarned;
  }

  @override
  Future<List<BattleRoomModel>> fetchBattleHistory({int limit = 30}) async {
    final uid = currentUid;
    if (uid == null) return const [];

    try {
      final rows = await _db
          .from(SupabaseTables.battles)
          .select()
          .contains('participant_ids', [uid])
          .eq('status', BattleStatus.completed.value)
          .order('completed_at', ascending: false)
          .limit(limit);

      final list = (rows as List)
          .cast<Map<String, dynamic>>()
          .map(
            (r) => BattleRoomModel.fromMap(
              SupabaseDb.battleRowToCamelMap(r),
              docId: r['id']?.toString(),
            ),
          )
          .toList()
        ..sort(
          (a, b) => (b.completedAt ?? b.createdAt)
              .compareTo(a.completedAt ?? a.createdAt),
        );
      return list;
    } catch (e) {
      debugPrint('[ARENA] fetchBattleHistory error: $e');
      return const [];
    }
  }

  @override
  Future<List<ArenaPlayerModel>> searchPlayers(String query) async {
    final uid = currentUid;
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final pattern = '%$trimmed%';
    final rows = await _db
        .from(SupabaseTables.users)
        .select()
        .or('username.ilike.$pattern,display_name.ilike.$pattern,name.ilike.$pattern')
        .limit(40);

    final list = <ArenaPlayerModel>[];
    for (final row in (rows as List).cast<Map<String, dynamic>>()) {
      final id = (row['id'] ?? '').toString();
      if (id == uid) continue;
      list.add(
        ArenaPlayerModel.fromUserMap(
          SupabaseDb.userRowToCamelMap(row),
          docId: id,
        ),
      );
    }
    list.sort((a, b) => a.displayName.compareTo(b.displayName));
    return list;
  }

  @override
  Stream<List<ArenaPlayerModel>> watchFriends() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _db
        .from(SupabaseTables.users)
        .stream(primaryKey: ['id'])
        .map((rows) {
      final players = rows
          .where((r) => (r['id'] ?? '').toString() != uid)
          .map(
            (r) => ArenaPlayerModel.fromUserMap(
              SupabaseDb.userRowToCamelMap(r),
              docId: r['id']?.toString(),
            ),
          )
          .toList()
        ..sort((a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return players;
    });
  }

  @override
  Stream<List<FriendRequestModel>> watchFriendRequests() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _db
        .from(SupabaseTables.friendRequests)
        .stream(primaryKey: ['sender_uid', 'receiver_uid'])
        .asyncMap((rows) async {
      final relevant = rows
          .where(
            (r) =>
                r['status'] == 'pending' &&
                (r['sender_uid'] == uid || r['receiver_uid'] == uid),
          )
          .toList();
      if (relevant.isEmpty) return <FriendRequestModel>[];

      final otherUids = relevant
          .map(
            (r) => (r['sender_uid'] == uid ? r['receiver_uid'] : r['sender_uid'])
                .toString(),
          )
          .toSet()
          .toList();

      final userRows = await _db
          .from(SupabaseTables.users)
          .select('id, display_name, name, username, photo_url, level')
          .inFilter('id', otherUids);
      final userById = <String, Map<String, dynamic>>{
        for (final u in (userRows as List).cast<Map<String, dynamic>>())
          (u['id'] ?? '').toString(): u,
      };

      return relevant.map((r) {
        final isOutgoing = r['sender_uid'] == uid;
        final otherUid =
            (isOutgoing ? r['receiver_uid'] : r['sender_uid']).toString();
        final u = userById[otherUid];
        final name = ((u?['display_name'] as String?)?.trim().isNotEmpty == true
                ? u!['display_name'] as String
                : (u?['name'] as String?)) ??
            'Player';
        final photo = (u?['photo_url'] as String? ?? '').trim();
        return FriendRequestModel(
          otherUid: otherUid,
          otherName: name,
          otherUsername: (u?['username'] as String? ?? '').trim(),
          otherPhotoUrl: photo.startsWith('http') ? photo : '',
          otherLevel: (u?['level'] as num?)?.toInt() ?? 1,
          direction: isOutgoing
              ? FriendRequestDirection.outgoing
              : FriendRequestDirection.incoming,
          createdAt:
              SupabaseDb.parseDateTime(r['created_at']) ?? DateTime.now(),
        );
      }).toList();
    });
  }

  @override
  Future<void> sendFriendRequest(ArenaPlayerModel target) async {
    final me = await getCurrentPlayer();
    if (me.uid == target.uid) return;

    final existingFriend = await _db
        .from(SupabaseTables.userFriends)
        .select('friend_uid')
        .eq('user_id', me.uid)
        .eq('friend_uid', target.uid)
        .maybeSingle();
    if (existingFriend != null) {
      throw Exception('You are already friends with ${target.displayName}.');
    }

    final existingReq = await _db
        .from(SupabaseTables.friendRequests)
        .select('status')
        .or(
          'and(sender_uid.eq.${me.uid},receiver_uid.eq.${target.uid}),'
          'and(sender_uid.eq.${target.uid},receiver_uid.eq.${me.uid})',
        )
        .maybeSingle();
    if (existingReq != null && existingReq['status'] == 'pending') {
      throw Exception('A friend request is already pending.');
    }

    await _db.from(SupabaseTables.friendRequests).upsert({
      'sender_uid': me.uid,
      'receiver_uid': target.uid,
      'status': 'pending',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'sender_uid,receiver_uid');
  }

  @override
  Future<void> acceptFriendRequest(FriendRequestModel request) async {
    final me = await getCurrentPlayer();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await _db.from(SupabaseTables.userFriends).upsert([
      {
        'user_id': me.uid,
        'friend_uid': request.otherUid,
        'display_name': request.otherName,
        'username': request.otherUsername,
        'photo_url': request.otherPhotoUrl,
        'level': request.otherLevel,
        'created_at': nowIso,
      },
      {
        'user_id': request.otherUid,
        'friend_uid': me.uid,
        'display_name': me.displayName,
        'username': me.username,
        'photo_url': me.photoUrl,
        'level': me.level,
        'academic_track': me.academicTrack,
        'created_at': nowIso,
      },
    ], onConflict: 'user_id,friend_uid');

    await rejectOrCancelFriendRequest(request.otherUid);
  }

  @override
  Future<void> rejectOrCancelFriendRequest(String otherUid) async {
    final uid = currentUid;
    if (uid == null) return;
    await _db
        .from(SupabaseTables.friendRequests)
        .delete()
        .or(
          'and(sender_uid.eq.$uid,receiver_uid.eq.$otherUid),'
          'and(sender_uid.eq.$otherUid,receiver_uid.eq.$uid)',
        );
  }

  @override
  Future<void> removeFriend(String friendUid) async {
    final uid = currentUid;
    if (uid == null) return;
    await _db
        .from(SupabaseTables.userFriends)
        .delete()
        .or(
          'and(user_id.eq.$uid,friend_uid.eq.$friendUid),'
          'and(user_id.eq.$friendUid,friend_uid.eq.$uid)',
        );
  }

  @override
  Stream<List<BattleInvitationModel>> watchPendingInvitations() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _db
        .from(SupabaseTables.battleInvitations)
        .stream(primaryKey: ['id'])
        .eq('invitee_uid', uid)
        .map((rows) => rows
            .where((r) => r['status'] == 'pending')
            .map(
              (r) => BattleInvitationModel.fromMap(
                SupabaseDb.invitationRowToCamelMap(r),
                docId: r['id']?.toString(),
              ),
            )
            .where((inv) => !inv.isExpired)
            .toList());
  }

  @override
  Stream<List<ArenaNotificationModel>> watchNotifications() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _db
        .from(SupabaseTables.arenaNotifications)
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(20)
        .map((rows) => rows
            .map(
              (r) => ArenaNotificationModel.fromMap(
                SupabaseDb.notificationRowToCamelMap(r),
                docId: r['id']?.toString(),
              ),
            )
            .toList());
  }

  @override
  Future<void> sendBattleInvitation({
    required BattleRoomModel battle,
    required ArenaPlayerModel friend,
  }) async {
    final me = await getCurrentPlayer();
    final invId = _uuid.v4();
    final inv = BattleInvitationModel(
      id: invId,
      battleId: battle.id,
      roomCode: battle.roomCode,
      inviteLink: battle.inviteLink,
      inviterUid: me.uid,
      inviterName: me.displayName,
      inviterPhotoUrl: me.photoUrl,
      inviterLevel: me.level,
      inviteeUid: friend.uid,
      inviteeName: friend.displayName,
      category: battle.category,
      difficulty: battle.difficulty,
      questionCount: battle.questionCount,
      status: 'pending',
      createdAt: DateTime.now(),
      expiresAt: battle.expiresAt,
    );

    await _db
        .from(SupabaseTables.battleInvitations)
        .insert(SupabaseDb.invitationCamelToRow(inv.toMap()));

    await _db.from(SupabaseTables.arenaNotifications).insert({
      'id': invId,
      'user_id': friend.uid,
      'title': 'Battle invitation',
      'body':
      '${me.displayName} (@${me.username}) invited you to a ${battle.category} ${battle.difficulty.value} battle. Room ${battle.roomCode}.',
      'type': 'battle_invite',
      'battle_id': battle.id,
      'room_code': battle.roomCode,
      'inviter_uid': me.uid,
      'inviter_name': me.displayName,
      'inviter_photo_url': me.photoUrl,
      'is_read': false,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });

    if (battle.isPrivate && !battle.allowedGuestUids.contains(friend.uid)) {
      final nextAllowed = {...battle.allowedGuestUids, friend.uid}.toList();
      await _db
          .from(SupabaseTables.battles)
          .update({'allowed_guest_uids': nextAllowed})
          .eq('id', battle.id);
    }
  }

  @override
  Future<void> expireStaleInvitations() async {
    final uid = currentUid;
    if (uid == null) return;

    final rows = await _db
        .from(SupabaseTables.battleInvitations)
        .select()
        .eq('invitee_uid', uid)
        .eq('status', 'pending');

    final list = (rows as List).cast<Map<String, dynamic>>();
    if (list.isEmpty) return;

    final expiredIds = <String>[];
    final notifications = <Map<String, dynamic>>[];

    for (final row in list) {
      final inv = BattleInvitationModel.fromMap(
        SupabaseDb.invitationRowToCamelMap(row),
        docId: row['id']?.toString(),
      );
      if (!inv.isExpired) continue;
      expiredIds.add(inv.id);
      notifications.add({
        'id': _uuid.v4(),
        'user_id': uid,
        'title': 'Invitation expired',
        'body':
            'The battle invitation from ${inv.inviterName} (${inv.category}) has expired.',
        'type': 'battle_invite_expired',
        'battle_id': inv.battleId,
        'room_code': inv.roomCode,
        'inviter_name': inv.inviterName,
        'is_read': false,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    }

    if (expiredIds.isEmpty) return;

    await _db
        .from(SupabaseTables.battleInvitations)
        .update({'status': 'expired'})
        .inFilter('id', expiredIds);
    await _db.from(SupabaseTables.arenaNotifications).insert(notifications);
  }

  @override
  Future<BattleRoomModel?> respondToInvitation({
    required BattleInvitationModel invitation,
    required bool accept,
  }) async {
    final me = await getCurrentPlayer();

    if (invitation.isExpired) {
      await _db
          .from(SupabaseTables.battleInvitations)
          .update({'status': 'expired'})
          .eq('id', invitation.id);
      throw Exception('This invitation has expired.');
    }

    await _db
        .from(SupabaseTables.battleInvitations)
        .update({'status': accept ? 'accepted' : 'rejected'})
        .eq('id', invitation.id);

    await _db.from(SupabaseTables.arenaNotifications).insert({
      'id': _uuid.v4(),
      'user_id': invitation.inviterUid,
      'title': accept ? 'Battle Accepted!' : 'Invitation Declined',
      'body': accept
          ? '${me.displayName} accepted your ${invitation.category} battle!'
          : '${me.displayName} declined your ${invitation.category} battle invitation.',
      'type': accept ? 'battle_accepted' : 'battle_rejected',
      'battle_id': invitation.battleId,
      'is_read': false,
      'actorName': me.displayName,
      'category': invitation.category,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });

    if (!accept) return null;
    return joinBattleRoom(invitation.battleId);
  }

  @override
  Future<void> markNotificationsRead() async {
    final uid = currentUid;
    if (uid == null) return;
    await _db
        .from(SupabaseTables.arenaNotifications)
        .update({'is_read': true})
        .eq('user_id', uid)
        .eq('is_read', false);
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<List<QuizQuestionModel>> _generateOrSelectQuestions({
    required String category,
    required QuizDifficulty difficulty,
    required int count,
  }) async {
    // 1. Try generating tailored battle questions with Gemini AI.
    try {
      final schema = Schema.object(
        properties: {
          'questions': Schema.array(
            items: Schema.object(
              properties: {
                'question': Schema.string(),
                'options': Schema.array(items: Schema.string()),
                'correctOptionIndex': Schema.integer(),
                'explanation': Schema.string(),
              },
            ),
          ),
        },
      );

      final response = await GeminiService.generateContent(
        model: GeminiService.defaultModelName,
        parts: [
          TextPart(
            'Generate $count ${difficulty.value} multiple-choice quiz questions '
            'about "$category". Each question must have 4 concise options, '
            'a 0-based correctOptionIndex (0..3), and a brief explanation.',
          ),
        ],
        systemInstruction:
            'You are a university quiz generator. Return valid JSON only.',
        responseSchema: schema,
      );

      final text = response.text;
      if (text != null && text.trim().isNotEmpty) {
        final decoded = jsonDecode(text) as Map<String, dynamic>;
        final rawList = decoded['questions'] as List<dynamic>? ?? const [];
        final parsed = <QuizQuestionModel>[];
        for (var i = 0; i < rawList.length; i++) {
          final item = (rawList[i] as Map).cast<String, dynamic>();
          final opts = (item['options'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList();
          if (opts.length < 2) continue;
          final idx = ((item['correctOptionIndex'] as num?)?.toInt() ?? 0)
              .clamp(0, opts.length - 1);
          parsed.add(
            QuizQuestionModel(
              id: 'bq_${i + 1}',
              type: QuizQuestionType.multipleChoice,
              question: item['question'] as String? ?? '',
              options: opts,
              correctOptionIndex: idx,
              correctAnswer: opts[idx],
              explanation: item['explanation'] as String? ?? '',
              topicTag: category,
              difficulty: difficulty,
            ),
          );
        }
        if (parsed.isNotEmpty) return parsed.take(count).toList();
      }
    } catch (e) {
      debugPrint('[ARENA] Gemini question generation fallback: $e');
    }

    // 2. Fallback: select MCQ questions from Supabase quizzes table.
    try {
      final rows = await _db
          .from(SupabaseTables.quizzes)
          .select()
          .limit(15);
      final pool = <QuizQuestionModel>[];
      for (final row in (rows as List).cast<Map<String, dynamic>>()) {
        final quiz = GeneratedQuizModel.fromMap(
          SupabaseDb.quizRowToCamelMap(row),
        );
        for (final q in quiz.questions) {
          if (q.type == QuizQuestionType.multipleChoice &&
              q.options.length >= 2) {
            pool.add(q);
          }
        }
      }
      if (pool.isNotEmpty) {
        pool.shuffle();
        return pool.take(count).toList();
      }
    } catch (e) {
      debugPrint('[ARENA] Supabase quiz pool fallback: $e');
    }

    // 3. Last resort built-in questions so battle creation always succeeds.
    return _fallbackQuestions(category, difficulty).take(count).toList();
  }

  List<QuizQuestionModel> _fallbackQuestions(
    String category,
    QuizDifficulty difficulty,
  ) {
    return [
      QuizQuestionModel(
        id: 'fb_1',
        type: QuizQuestionType.multipleChoice,
        question:
            'In $category, which study method yields the highest long-term retention?',
        options: const [
          'Spaced repetition & active recall',
          'Passive re-reading once',
          'Highlighting every sentence',
          'Cramming the night before',
        ],
        correctOptionIndex: 0,
        correctAnswer: 'Spaced repetition & active recall',
        explanation:
            'Active recall combined with spaced repetition strengthens memory consolidation.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_2',
        type: QuizQuestionType.multipleChoice,
        question:
            'Which organelle is primarily responsible for ATP synthesis in eukaryotic cells?',
        options: const [
          'Golgi apparatus',
          'Mitochondria',
          'Lysosome',
          'Smooth ER',
        ],
        correctOptionIndex: 1,
        correctAnswer: 'Mitochondria',
        explanation:
            'Mitochondria generate most of the cell supply of ATP via oxidative phosphorylation.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_3',
        type: QuizQuestionType.multipleChoice,
        question:
            'What is the time complexity of binary search on a sorted array of size n?',
        options: const ['O(n)', 'O(log n)', 'O(n log n)', 'O(1)'],
        correctOptionIndex: 1,
        correctAnswer: 'O(log n)',
        explanation:
            'Binary search halves the search space on each comparison.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_4',
        type: QuizQuestionType.multipleChoice,
        question:
            'Which electrolyte is the primary extracellular cation in human plasma?',
        options: const ['Potassium', 'Sodium', 'Magnesium', 'Phosphate'],
        correctOptionIndex: 1,
        correctAnswer: 'Sodium',
        explanation:
            'Sodium (Na+) is the main extracellular cation maintaining plasma osmolality.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_5',
        type: QuizQuestionType.multipleChoice,
        question:
            'Which law states that current through a conductor is proportional to voltage?',
        options: const [
          'Faraday\'s Law',
          'Ohm\'s Law',
          'Kirchhoff\'s Law',
          'Coulomb\'s Law',
        ],
        correctOptionIndex: 1,
        correctAnswer: 'Ohm\'s Law',
        explanation: 'Ohm\'s Law states V = I * R.',
        topicTag: category,
        difficulty: difficulty,
      ),
    ];
  }
}
