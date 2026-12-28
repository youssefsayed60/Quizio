import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/Gemini/gemini_service.dart';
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

class FirestoreArenaRepository implements ArenaRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final Uuid _uuid;

  FirestoreArenaRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    Uuid? uuid,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _uuid = uuid ?? const Uuid();

  @override
  String? get currentUid => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection(AppConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _battlesRef =>
      _firestore.collection('battles');

  @override
  Future<ArenaPlayerModel> getCurrentPlayer() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please sign in to access the Battle Arena.');
    }
    final doc = await _usersRef.doc(user.uid).get();
    if (doc.exists && doc.data() != null) {
      return ArenaPlayerModel.fromUserMap(doc.data()!, docId: doc.id);
    }
    return ArenaPlayerModel(
      uid: user.uid,
      displayName: user.displayName ?? user.email?.split('@').first ?? 'Player',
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

    await _battlesRef.doc(battleId).set(room.toMap());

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

    await _battlesRef.doc(battleId).set(room.toMap());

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
      throw Exception('Please sign in to join a battle.');
    }

    final code = parseRoomCode(rawInput);
    if (code.length < 4) {
      throw Exception('Invalid room code or invitation link.');
    }

    final snap = await _battlesRef
        .where('roomCode', isEqualTo: code)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) {
      throw Exception('Invalid room code or invitation link.');
    }

    final doc = snap.docs.first;
    final room = BattleRoomModel.fromMap(doc.data(), docId: doc.id);

    if (room.status == BattleStatus.cancelled || room.isExpired) {
      if (room.isExpired) {
        // Rooms that never started are deleted entirely once the timer ends.
        await _battlesRef.doc(room.id).delete();
      }
      throw Exception('This battle room has expired or been cancelled.');
    }

    if (room.status == BattleStatus.completed) {
      throw Exception('This battle has already ended.');
    }

    if (room.hasGuest && room.guestUid != uid && room.hostUid != uid) {
      throw Exception('This battle room is already full.');
    }

    if (room.isPrivate &&
        room.hostUid != uid &&
        room.allowedGuestUids.isNotEmpty &&
        !room.allowedGuestUids.contains(uid)) {
      throw Exception('This is a private battle. You are not invited.');
    }

    return room;
  }

  @override
  Future<BattleRoomModel> joinBattleRoom(String battleId) async {
    final guest = await getCurrentPlayer();
    final docRef = _battlesRef.doc(battleId);

    // Rooms that never started are deleted entirely once the timer ends.
    final preSnap = await docRef.get();
    if (preSnap.exists && preSnap.data() != null) {
      final preRoom =
          BattleRoomModel.fromMap(preSnap.data()!, docId: preSnap.id);
      if (preRoom.isExpired) {
        await docRef.delete();
        throw Exception('This battle room has expired.');
      }
    }

    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Battle room not found.');
      }

      final room = BattleRoomModel.fromMap(snap.data()!, docId: snap.id);
      if (room.status == BattleStatus.cancelled || room.isExpired) {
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

      tx.update(docRef, {
        'guestUid': guest.uid,
        'guestName': guest.displayName,
        'guestPhotoUrl': guest.photoUrl,
        'guestLevel': guest.level,
        'participantIds': updatedParticipants,
        'status': BattleStatus.countdown.value,
        'countdownStartAt': Timestamp.fromDate(now),
        'startedAt': Timestamp.fromDate(startTime),
        'questionStartedAt': Timestamp.fromDate(startTime),
      });

      return BattleRoomModel.fromMap({
        ...snap.data()!,
        'guestUid': guest.uid,
        'guestName': guest.displayName,
        'guestPhotoUrl': guest.photoUrl,
        'guestLevel': guest.level,
        'participantIds': updatedParticipants,
        'status': BattleStatus.countdown.value,
        'countdownStartAt': Timestamp.fromDate(now),
        'startedAt': Timestamp.fromDate(startTime),
        'questionStartedAt': Timestamp.fromDate(startTime),
      }, docId: snap.id);
    });
  }

  @override
  Stream<List<BattleRoomModel>> watchPublicRooms() {
    final uid = currentUid;
    return _battlesRef
        .where('status', isEqualTo: BattleStatus.waiting.value)
        .where('isPrivate', isEqualTo: false)
        .limit(50)
        .snapshots()
        .map((snap) {
      final rooms = snap.docs
          .map((d) => BattleRoomModel.fromMap(d.data(), docId: d.id))
          .where((room) =>
              !room.hasGuest &&
              !room.isExpired &&
              room.hostUid != uid &&
              !room.participantIds.contains(uid))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return rooms;
    });
  }

  @override
  Future<void> cleanupExpiredRooms() async {
    try {
      final snap = await _battlesRef
          .where('status',
              whereIn: [
                BattleStatus.waiting.value,
                BattleStatus.expired.value,
              ])
          .limit(100)
          .get();

      final staleDocs = snap.docs.where((d) {
        final room = BattleRoomModel.fromMap(d.data(), docId: d.id);
        return room.isExpired;
      }).toList();
      if (staleDocs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in staleDocs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      debugPrint('[ARENA] Deleted ${staleDocs.length} expired room(s).');
    } catch (e) {
      debugPrint('[ARENA] cleanupExpiredRooms error: $e');
    }
  }

  @override
  Stream<BattleRoomModel?> watchMyOpenRoom() {
    final uid = currentUid;
    if (uid == null) return Stream.value(null);
    return _battlesRef
        .where('hostUid', isEqualTo: uid)
        .limit(20)
        .snapshots()
        .map((snap) {
      BattleRoomModel? latest;
      for (final doc in snap.docs) {
        final room = BattleRoomModel.fromMap(doc.data(), docId: doc.id);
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
    final docRef = _battlesRef.doc(battleId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) return;
    final room = BattleRoomModel.fromMap(snap.data()!, docId: snap.id);
    if (room.status != BattleStatus.waiting) {
      throw Exception('Only waiting rooms can be closed.');
    }
    await docRef.delete();
  }

  @override
  Future<BattleRoomModel> quickMatch({
    String category = 'General Knowledge',
    QuizDifficulty difficulty = QuizDifficulty.medium,
  }) async {
    final uid = currentUid;
    if (uid == null) {
      throw Exception('Please sign in to play Quick Match.');
    }

    final snap = await _battlesRef
        .where('status', isEqualTo: BattleStatus.waiting.value)
        .where('isPrivate', isEqualTo: false)
        .limit(10)
        .get();

    for (final doc in snap.docs) {
      final room = BattleRoomModel.fromMap(doc.data(), docId: doc.id);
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
    return _battlesRef.doc(battleId).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return BattleRoomModel.fromMap(snap.data()!, docId: snap.id);
    });
  }

  @override
  Future<void> startBattleIfReady(String battleId) async {
    final docRef = _battlesRef.doc(battleId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) return;
      final room = BattleRoomModel.fromMap(snap.data()!, docId: snap.id);
      if (room.status != BattleStatus.countdown) return;
      final now = DateTime.now();
      final startAt = room.startedAt ?? now;
      if (now.isBefore(startAt)) return;

      tx.update(docRef, {
        'status': BattleStatus.inProgress.value,
        'questionStartedAt': Timestamp.fromDate(now),
      });
    });
  }

  @override
  Future<void> submitAnswer({
    required String battleId,
    required int questionIndex,
    required int selectedOptionIndex,
  }) async {
    final uid = currentUid;
    if (uid == null) return;

    final docRef = _battlesRef.doc(battleId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) return;
      final room = BattleRoomModel.fromMap(snap.data()!, docId: snap.id);
      if (room.status != BattleStatus.inProgress) return;
      if (room.currentQuestionIndex != questionIndex) return;
      if (questionIndex < 0 || questionIndex >= room.questions.length) return;

      final isHost = room.hostUid == uid;
      final isGuest = room.guestUid == uid;
      if (!isHost && !isGuest) return;

      final existingMap = isHost ? room.hostAnswers : room.guestAnswers;
      if (existingMap.containsKey(questionIndex)) {
        // Prevent multiple submissions for the same question.
        return;
      }

      final now = DateTime.now();
      final qStart = room.questionStartedAt ?? now;
      final elapsedMs = now.difference(qStart).inMilliseconds.clamp(0, 600000);
      final limitMs = room.questionTimeLimitSeconds * 1000;
      if (elapsedMs > limitMs + 2000) {
        // Prevent answering after the question deadline.
        return;
      }

      final question = room.questions[questionIndex];
      final isCorrect = question.correctOptionIndex == selectedOptionIndex;
      final remainingRatio =
          ((limitMs - elapsedMs) / limitMs).clamp(0.0, 1.0);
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
      final updatedGuestAnswers = Map<int, BattleAnswerRecord>.from(room.guestAnswers);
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
        // First answer ends the question. A wrong answer hands the points
        // to the opponent, even if the opponent never answers.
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
        if (isHost) 'hostAnswers.$questionIndex': record.toMap(),
        if (isGuest) 'guestAnswers.$questionIndex': record.toMap(),
        'hostScore': nextHostScore,
        'guestScore': nextGuestScore,
        'hostCorrectCount': nextHostCorrect,
        'guestCorrectCount': nextGuestCorrect,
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

      tx.update(docRef, updates);
    });
  }

  @override
  Future<void> advanceQuestionOnTimeout({
    required String battleId,
    required int questionIndex,
  }) async {
    final docRef = _battlesRef.doc(battleId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) return;
      final room = BattleRoomModel.fromMap(snap.data()!, docId: snap.id);
      if (room.status != BattleStatus.inProgress) return;
      if (room.currentQuestionIndex != questionIndex) return;

      final now = DateTime.now();
      final qStart = room.questionStartedAt ?? now;
      if (now.difference(qStart).inSeconds < room.questionTimeLimitSeconds) {
        return;
      }

      final updates = <String, dynamic>{};
      if (!room.hostAnswers.containsKey(questionIndex)) {
        updates['hostAnswers.$questionIndex'] = BattleAnswerRecord(
          questionIndex: questionIndex,
          isCorrect: false,
          isUnanswered: true,
          pointsEarned: 0,
          elapsedMs: room.questionTimeLimitSeconds * 1000,
          answeredAt: now,
        ).toMap();
      }
      if (room.hasGuest && !room.guestAnswers.containsKey(questionIndex)) {
        updates['guestAnswers.$questionIndex'] = BattleAnswerRecord(
          questionIndex: questionIndex,
          isCorrect: false,
          isUnanswered: true,
          pointsEarned: 0,
          elapsedMs: room.questionTimeLimitSeconds * 1000,
          answeredAt: now,
        ).toMap();
      }

      _applyNextStepUpdates(
        updates: updates,
        room: room,
        currentIndex: questionIndex,
        hostScore: room.hostScore,
        guestScore: room.guestScore,
        now: now,
      );

      tx.update(docRef, updates);
    });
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
      updates['currentQuestionIndex'] = currentIndex + 1;
      updates['questionStartedAt'] = Timestamp.fromDate(now);
    } else {
      final isDraw = hostScore == guestScore;
      final winnerUid = isDraw
          ? null
          : (hostScore > guestScore ? room.hostUid : room.guestUid);
      updates['status'] = BattleStatus.completed.value;
      updates['completedAt'] = Timestamp.fromDate(now);
      updates['isDraw'] = isDraw;
      updates['winnerUid'] = winnerUid;
    }
  }

  @override
  Future<void> cancelBattle(String battleId) async {
    await _battlesRef.doc(battleId).update({
      'status': BattleStatus.cancelled.value,
    });
  }

  @override
  Future<int> recordBattleResultIfNeeded(String battleId) async {
    final uid = currentUid;
    if (uid == null) return 0;

    final battleRef = _battlesRef.doc(battleId);
    final userRef = _usersRef.doc(uid);

    return _firestore.runTransaction((tx) async {
      final battleSnap = await tx.get(battleRef);
      if (!battleSnap.exists || battleSnap.data() == null) return 0;
      final room = BattleRoomModel.fromMap(battleSnap.data()!, docId: battleSnap.id);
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

      final userSnap = await tx.get(userRef);
      final userData = userSnap.data() ?? const <String, dynamic>{};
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

      tx.update(battleRef, {
        'resultsRecordedForUids': FieldValue.arrayUnion([uid]),
      });

      tx.set(
        userRef,
        {
          'totalXp': nextXp,
          'xp': nextXp,
          'level': nextLevel,
          'levelProgress': nextLevelProgress,
          'battlesPlayed': prevPlayed + 1,
          'battlesWon': prevWon + (outcome == BattleOutcome.win ? 1 : 0),
          'battlesDrawn': prevDrawn + (outcome == BattleOutcome.draw ? 1 : 0),
          'battlesLost': prevLost + (outcome == BattleOutcome.loss ? 1 : 0),
        },
        SetOptions(merge: true),
      );

      tx.set(userRef.collection('recent_battles').doc(battleId), {
        'id': battleId,
        'opponentName': oppName,
        'opponentAvatarUrl': oppPhoto,
        'topicTag': room.category,
        'myScore': myScore,
        'opponentScore': oppScore,
        'timeAgo': 'Just now',
        'xpEarned': xpEarned,
        'eloDelta': outcome == BattleOutcome.win
            ? 18
            : (outcome == BattleOutcome.draw ? 0 : -10),
        'isWin': outcome == BattleOutcome.win,
        'isDraw': outcome == BattleOutcome.draw,
        'completedAt': Timestamp.fromDate(room.completedAt ?? DateTime.now()),
      });

      return xpEarned;
    });
  }

  @override
  Future<List<BattleRoomModel>> fetchBattleHistory({int limit = 30}) async {
    final uid = currentUid;
    if (uid == null) return const [];

    try {
      final snap = await _battlesRef
          .where('participantIds', arrayContains: uid)
          .where('status', isEqualTo: BattleStatus.completed.value)
          .limit(limit)
          .get();

      final list = snap.docs
          .map((d) => BattleRoomModel.fromMap(d.data(), docId: d.id))
          .toList()
        ..sort((a, b) =>
            (b.completedAt ?? b.createdAt).compareTo(a.completedAt ?? a.createdAt));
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

    final lower = trimmed.toLowerCase();
    final capitalized = trimmed.length == 1
        ? trimmed.toUpperCase()
        : '${trimmed[0].toUpperCase()}${trimmed.substring(1).toLowerCase()}';
    final prefixes = <String>{trimmed, lower, capitalized};

    final results = <String, ArenaPlayerModel>{};

    Future<void> collect(Query<Map<String, dynamic>> queryRef) async {
      final snap = await queryRef.limit(20).get();
      for (final doc in snap.docs) {
        if (doc.id == uid) continue;
        results[doc.id] =
            ArenaPlayerModel.fromUserMap(doc.data(), docId: doc.id);
      }
    }

    try {
      await collect(
        _usersRef
            .orderBy('username')
            .startAt([lower])
            .endAt(['$lower\uf8ff']),
      );
      for (final prefix in prefixes) {
        await collect(
          _usersRef
              .orderBy('displayName')
              .startAt([prefix])
              .endAt(['$prefix\uf8ff']),
        );
      }
    } catch (e) {
      debugPrint('[ARENA] prefix player search fallback: $e');
    }

    if (results.isEmpty) {
      final snap = await _usersRef.limit(150).get();
      for (final doc in snap.docs) {
        if (doc.id == uid) continue;
        final player = ArenaPlayerModel.fromUserMap(doc.data(), docId: doc.id);
        if (player.displayName.toLowerCase().contains(lower) ||
            player.username.toLowerCase().contains(lower)) {
          results[doc.id] = player;
        }
      }
    }

    final list = results.values.toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    return list;
  }

  @override
  Stream<List<ArenaPlayerModel>> watchFriends() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _usersRef.snapshots().map((snap) => snap.docs
        .where((d) => d.id != uid)
        .map((d) => ArenaPlayerModel.fromUserMap(d.data(), docId: d.id))
        .toList()
      ..sort((a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase())));
  }

  @override
  Stream<List<FriendRequestModel>> watchFriendRequests() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _usersRef
        .doc(uid)
        .collection('friend_requests')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => FriendRequestModel.fromMap(d.data(), docId: d.id))
            .toList());
  }

  @override
  Future<void> sendFriendRequest(ArenaPlayerModel target) async {
    final me = await getCurrentPlayer();
    if (me.uid == target.uid) return;

    // Prevent duplicate friend requests or sending to existing friend.
    final friendDoc = await _usersRef
        .doc(me.uid)
        .collection('friends')
        .doc(target.uid)
        .get();
    if (friendDoc.exists) {
      throw Exception('You are already friends with ${target.displayName}.');
    }

    final existingReq = await _usersRef
        .doc(me.uid)
        .collection('friend_requests')
        .doc(target.uid)
        .get();
    if (existingReq.exists) {
      throw Exception('A friend request is already pending.');
    }

    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();

    batch.set(
      _usersRef.doc(me.uid).collection('friend_requests').doc(target.uid),
      {
        'direction': 'outgoing',
        'toUid': target.uid,
        'toName': target.displayName,
        'toUsername': target.username,
        'toPhotoUrl': target.photoUrl,
        'toLevel': target.level,
        'status': 'pending',
        'createdAt': now,
      },
    );

    batch.set(
      _usersRef.doc(target.uid).collection('friend_requests').doc(me.uid),
      {
        'direction': 'incoming',
        'fromUid': me.uid,
        'fromName': me.displayName,
        'fromUsername': me.username,
        'fromPhotoUrl': me.photoUrl,
        'fromLevel': me.level,
        'status': 'pending',
        'createdAt': now,
      },
    );

    await batch.commit();
  }

  @override
  Future<void> acceptFriendRequest(FriendRequestModel request) async {
    final me = await getCurrentPlayer();
    final batch = _firestore.batch();

    batch.set(
      _usersRef.doc(me.uid).collection('friends').doc(request.otherUid),
      {
        'uid': request.otherUid,
        'displayName': request.otherName,
        'username': request.otherUsername,
        'photoUrl': request.otherPhotoUrl,
        'level': request.otherLevel,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );

    batch.set(
      _usersRef.doc(request.otherUid).collection('friends').doc(me.uid),
      me.toFriendMap(),
    );

    batch.delete(
      _usersRef.doc(me.uid).collection('friend_requests').doc(request.otherUid),
    );
    batch.delete(
      _usersRef.doc(request.otherUid).collection('friend_requests').doc(me.uid),
    );

    await batch.commit();
  }

  @override
  Future<void> rejectOrCancelFriendRequest(String otherUid) async {
    final uid = currentUid;
    if (uid == null) return;
    final batch = _firestore.batch();
    batch.delete(_usersRef.doc(uid).collection('friend_requests').doc(otherUid));
    batch.delete(_usersRef.doc(otherUid).collection('friend_requests').doc(uid));
    await batch.commit();
  }

  @override
  Future<void> removeFriend(String friendUid) async {
    final uid = currentUid;
    if (uid == null) return;
    final batch = _firestore.batch();
    batch.delete(_usersRef.doc(uid).collection('friends').doc(friendUid));
    batch.delete(_usersRef.doc(friendUid).collection('friends').doc(uid));
    await batch.commit();
  }

  @override
  Stream<List<BattleInvitationModel>> watchPendingInvitations() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _usersRef
        .doc(uid)
        .collection('battle_invitations')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => BattleInvitationModel.fromMap(d.data(), docId: d.id))
            .where((inv) => !inv.isExpired)
            .toList());
  }

  @override
  Stream<List<ArenaNotificationModel>> watchNotifications() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _usersRef
        .doc(uid)
        .collection('arena_notifications')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ArenaNotificationModel.fromMap(d.data(), docId: d.id))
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

    final batch = _firestore.batch();
    batch.set(
      _usersRef.doc(friend.uid).collection('battle_invitations').doc(invId),
      inv.toMap(),
    );
    batch.set(
      _usersRef.doc(friend.uid).collection('arena_notifications').doc(invId),
      {
        'id': invId,
        'title': 'Battle invitation',
        'body':
            '${me.displayName} (@${me.username}) invited you to a ${battle.category} ${battle.difficulty.value} battle. Room ${battle.roomCode}.',
        'type': 'battle_invite',
        'battleId': battle.id,
        'roomCode': battle.roomCode,
        'inviterUid': me.uid,
        'inviterName': me.displayName,
        'inviterPhotoUrl': me.photoUrl,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    if (battle.isPrivate) {
      batch.update(_battlesRef.doc(battle.id), {
        'allowedGuestUids': FieldValue.arrayUnion([friend.uid]),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> expireStaleInvitations() async {
    final uid = currentUid;
    if (uid == null) return;

    final snap = await _usersRef
        .doc(uid)
        .collection('battle_invitations')
        .where('status', isEqualTo: 'pending')
        .get();
    if (snap.docs.isEmpty) return;

    final batch = _firestore.batch();
    var changed = false;
    for (final doc in snap.docs) {
      final inv = BattleInvitationModel.fromMap(doc.data(), docId: doc.id);
      if (!inv.isExpired) continue;
      changed = true;
      batch.update(doc.reference, {'status': 'expired'});
      final notifId = _uuid.v4();
      batch.set(
        _usersRef.doc(uid).collection('arena_notifications').doc(notifId),
        {
          'id': notifId,
          'title': 'Invitation expired',
          'body':
              'The battle invitation from ${inv.inviterName} (${inv.category}) has expired.',
          'type': 'battle_invite_expired',
          'battleId': inv.battleId,
          'roomCode': inv.roomCode,
          'inviterName': inv.inviterName,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    }
    if (changed) await batch.commit();
  }

  @override
  Future<BattleRoomModel?> respondToInvitation({
    required BattleInvitationModel invitation,
    required bool accept,
  }) async {
    final me = await getCurrentPlayer();
    final invRef = _usersRef
        .doc(me.uid)
        .collection('battle_invitations')
        .doc(invitation.id);

    if (invitation.isExpired) {
      await invRef.update({'status': 'expired'});
      throw Exception('This invitation has expired.');
    }

    await invRef.update({'status': accept ? 'accepted' : 'rejected'});

    // Notify inviter of acceptance or rejection.
    final notifId = _uuid.v4();
    await _usersRef
        .doc(invitation.inviterUid)
        .collection('arena_notifications')
        .doc(notifId)
        .set({
      'id': notifId,
      'title': accept ? 'Battle Accepted!' : 'Invitation Declined',
      'body': accept
          ? '${me.displayName} accepted your ${invitation.category} battle!'
          : '${me.displayName} declined your ${invitation.category} battle invitation.',
      'type': accept ? 'battle_accepted' : 'battle_rejected',
      'battleId': invitation.battleId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!accept) return null;
    return joinBattleRoom(invitation.battleId);
  }

  @override
  Future<void> markNotificationsRead() async {
    final uid = currentUid;
    if (uid == null) return;
    final unread = await _usersRef
        .doc(uid)
        .collection('arena_notifications')
        .where('isRead', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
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

    // 2. Fallback: select MCQ questions from Firestore quizzes.
    try {
      final snap = await _firestore.collectionGroup('quizzes').limit(15).get();
      final pool = <QuizQuestionModel>[];
      for (final doc in snap.docs) {
        final quiz = GeneratedQuizModel.fromMap(doc.data());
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
      debugPrint('[ARENA] Firestore quiz pool fallback: $e');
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
        question: 'In $category, which study method yields the highest long-term retention?',
        options: const [
          'Spaced repetition & active recall',
          'Passive re-reading once',
          'Highlighting every sentence',
          'Cramming the night before',
        ],
        correctOptionIndex: 0,
        correctAnswer: 'Spaced repetition & active recall',
        explanation: 'Active recall combined with spaced repetition strengthens memory consolidation.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_2',
        type: QuizQuestionType.multipleChoice,
        question: 'Which organelle is primarily responsible for ATP synthesis in eukaryotic cells?',
        options: const [
          'Golgi apparatus',
          'Mitochondria',
          'Lysosome',
          'Smooth ER',
        ],
        correctOptionIndex: 1,
        correctAnswer: 'Mitochondria',
        explanation: 'Mitochondria generate most of the cell supply of ATP via oxidative phosphorylation.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_3',
        type: QuizQuestionType.multipleChoice,
        question: 'What is the time complexity of binary search on a sorted array of size n?',
        options: const ['O(n)', 'O(log n)', 'O(n log n)', 'O(1)'],
        correctOptionIndex: 1,
        correctAnswer: 'O(log n)',
        explanation: 'Binary search halves the search space on each comparison.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_4',
        type: QuizQuestionType.multipleChoice,
        question: 'Which electrolyte is the primary extracellular cation in human plasma?',
        options: const ['Potassium', 'Sodium', 'Magnesium', 'Phosphate'],
        correctOptionIndex: 1,
        correctAnswer: 'Sodium',
        explanation: 'Sodium (Na+) is the main extracellular cation maintaining plasma osmolality.',
        topicTag: category,
        difficulty: difficulty,
      ),
      QuizQuestionModel(
        id: 'fb_5',
        type: QuizQuestionType.multipleChoice,
        question: 'Which law states that current through a conductor is proportional to voltage?',
        options: const [
          'Faraday\'s Law',
          'Ohm\'s Law',
          'Kirchhoff\'s Law',
          'Coulomb\'s Law',
        ],
        correctOptionIndex: 1,
        correctAnswer: 'Ohm\'s Law',
        explanation: 'Ohm\'s Law defines V = I × R.',
        topicTag: category,
        difficulty: difficulty,
      ),
    ];
  }
}
