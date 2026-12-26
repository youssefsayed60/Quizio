import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../upload/data/models/generated_quiz_model.dart';
import '../models/quiz_attempt_model.dart';
import '../models/revision_question_model.dart';
import '../models/topic_performance_model.dart';

/// Local SQLite store for quizzes, attempts, revision list, and weak-topic analytics.
class QuizLocalDatabase {
  static const String _dbName = 'quizio_quiz.db';
  static const int _dbVersion = 1;

  Database? _database;

  String get _currentUserId {
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    final directory = await getApplicationDocumentsDirectory();
    final dbPath = p.join(directory.path, _dbName);
    debugPrint('[QUIZ_LOCAL_DB] Opening SQLite database at: $dbPath');

    _database = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        debugPrint('[QUIZ_LOCAL_DB] Creating tables (v$version)...');
        await db.execute('''
          CREATE TABLE saved_quizzes (
            id TEXT PRIMARY KEY,
            series_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            title TEXT NOT NULL,
            knowledge_domain TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE quiz_attempts (
            id TEXT PRIMARY KEY,
            quiz_id TEXT NOT NULL,
            series_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            quiz_title TEXT NOT NULL,
            difficulty TEXT NOT NULL,
            attempt_number INTEGER NOT NULL,
            score_percentage REAL NOT NULL,
            xp_earned INTEGER NOT NULL,
            completion_time_seconds INTEGER NOT NULL,
            payload_json TEXT NOT NULL,
            completed_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE revision_questions (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            question_id TEXT NOT NULL,
            academic_topic TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            added_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE topic_performance (
            topic_key TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            topic TEXT NOT NULL,
            knowledge_domain TEXT NOT NULL,
            total_answered INTEGER NOT NULL,
            correct_count INTEGER NOT NULL,
            incorrect_count INTEGER NOT NULL,
            last_mistake_at TEXT,
            last_updated_at TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<void> saveQuiz(GeneratedQuizModel quiz) async {
    final db = await database;
    final map = quiz.toMap();
    // Convert Firestore Timestamp to ISO8601 string for JSON serialization.
    final createdAt = map['createdAt'];
    if (createdAt is Timestamp) {
      map['createdAt'] = createdAt.toDate().toIso8601String();
    } else if (createdAt is DateTime) {
      map['createdAt'] = createdAt.toIso8601String();
    }

    final uid = quiz.userId.isNotEmpty ? quiz.userId : _currentUserId;
    await db.insert(
      'saved_quizzes',
      {
        'id': quiz.id,
        'series_id': quiz.seriesId,
        'user_id': uid,
        'title': quiz.title,
        'knowledge_domain': quiz.knowledgeDomain,
        'payload_json': jsonEncode(map),
        'created_at': quiz.createdAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    debugPrint(
      '[QUIZ_LOCAL_DB] SAVED quiz: id=${quiz.id}, seriesId=${quiz.seriesId}, '
      'title="${quiz.title}", questions=${quiz.questionCount}, uid=$uid',
    );
  }

  Future<List<GeneratedQuizModel>> getSavedQuizzes({int limit = 50}) async {
    final db = await database;
    final uid = _currentUserId;

    final rows = await db.query(
      'saved_quizzes',
      where: uid.isNotEmpty ? '(user_id = ? OR user_id = ?)' : null,
      whereArgs: uid.isNotEmpty ? [uid, ''] : null,
      orderBy: 'created_at DESC',
      limit: limit,
    );

    debugPrint(
      '[QUIZ_LOCAL_DB] READ saved_quizzes: count=${rows.length}, uid=$uid',
    );
    return rows
        .map(
          (row) => GeneratedQuizModel.fromMap(
            (jsonDecode(row['payload_json'] as String) as Map)
                .cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<GeneratedQuizModel?> getQuizById(String quizId) async {
    final db = await database;
    final rows = await db.query(
      'saved_quizzes',
      where: 'id = ?',
      whereArgs: [quizId],
      limit: 1,
    );
    debugPrint(
      '[QUIZ_LOCAL_DB] READ quiz by id=$quizId -> found=${rows.isNotEmpty}',
    );
    if (rows.isEmpty) return null;
    return GeneratedQuizModel.fromMap(
      (jsonDecode(rows.first['payload_json'] as String) as Map)
          .cast<String, dynamic>(),
    );
  }

  Future<void> saveAttempt(QuizAttemptModel attempt) async {
    final db = await database;
    final uid = attempt.userId.isNotEmpty ? attempt.userId : _currentUserId;

    await db.insert(
      'quiz_attempts',
      {
        'id': attempt.id,
        'quiz_id': attempt.quizId,
        'series_id': attempt.seriesId,
        'user_id': uid,
        'quiz_title': attempt.quizTitle,
        'difficulty': attempt.difficulty.value,
        'attempt_number': attempt.attemptNumber,
        'score_percentage': attempt.scorePercentage,
        'xp_earned': attempt.xpEarned,
        'completion_time_seconds': attempt.completionTimeSeconds,
        'payload_json': jsonEncode(attempt.toMap()),
        'completed_at': attempt.completedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    debugPrint(
      '[QUIZ_LOCAL_DB] SAVED quiz_attempt: id=${attempt.id}, quizId=${attempt.quizId}, '
      'seriesId=${attempt.seriesId}, attempt=#${attempt.attemptNumber}, '
      'difficulty=${attempt.difficulty.value}, score=${attempt.roundedScore}%, '
      'correct=${attempt.correctCount}, incorrect=${attempt.incorrectCount}, '
      'unanswered=${attempt.unansweredCount}, xp=+${attempt.xpEarned}, '
      'time=${attempt.completionTimeSeconds}s',
    );

    await _recordTopicPerformanceFromAttempt(attempt, uid);
  }

  Future<void> _recordTopicPerformanceFromAttempt(
    QuizAttemptModel attempt,
    String uid,
  ) async {
    final db = await database;
    final now = DateTime.now();

    for (final answer in attempt.answers) {
      if (answer.isUnanswered) continue;
      final topic = answer.academicTopic.trim().isNotEmpty
          ? answer.academicTopic.trim()
          : (attempt.knowledgeDomain.trim().isNotEmpty
              ? attempt.knowledgeDomain.trim()
              : 'General');
      final topicKey = '${uid}_${topic.toLowerCase()}';

      final existing = await db.query(
        'topic_performance',
        where: 'topic_key = ?',
        whereArgs: [topicKey],
        limit: 1,
      );

      if (existing.isEmpty) {
        await db.insert('topic_performance', {
          'topic_key': topicKey,
          'user_id': uid,
          'topic': topic,
          'knowledge_domain': attempt.knowledgeDomain,
          'total_answered': 1,
          'correct_count': answer.isCorrect ? 1 : 0,
          'incorrect_count': answer.isCorrect ? 0 : 1,
          'last_mistake_at': answer.isCorrect ? null : now.toIso8601String(),
          'last_updated_at': now.toIso8601String(),
        });
        debugPrint(
          '[QUIZ_LOCAL_DB] INSERT topic_performance: topic="$topic", '
          'isCorrect=${answer.isCorrect}, total=1',
        );
      } else {
        final row = existing.first;
        final total = (row['total_answered'] as num).toInt() + 1;
        final correct =
            (row['correct_count'] as num).toInt() + (answer.isCorrect ? 1 : 0);
        final incorrect =
            (row['incorrect_count'] as num).toInt() + (answer.isCorrect ? 0 : 1);

        await db.update(
          'topic_performance',
          {
            'total_answered': total,
            'correct_count': correct,
            'incorrect_count': incorrect,
            'last_mistake_at':
                answer.isCorrect ? row['last_mistake_at'] : now.toIso8601String(),
            'last_updated_at': now.toIso8601String(),
          },
          where: 'topic_key = ?',
          whereArgs: [topicKey],
        );
        debugPrint(
          '[QUIZ_LOCAL_DB] UPDATE topic_performance: topic="$topic", '
          'total=$total, correct=$correct, incorrect=$incorrect',
        );
      }
    }
  }

  Future<List<QuizAttemptModel>> getAllAttempts({int limit = 100}) async {
    final db = await database;
    final uid = _currentUserId;

    final rows = await db.query(
      'quiz_attempts',
      where: uid.isNotEmpty ? '(user_id = ? OR user_id = ?)' : null,
      whereArgs: uid.isNotEmpty ? [uid, ''] : null,
      orderBy: 'completed_at DESC',
      limit: limit,
    );

    debugPrint(
      '[QUIZ_LOCAL_DB] READ quiz_attempts: count=${rows.length}, uid=$uid',
    );
    return rows
        .map(
          (row) => QuizAttemptModel.fromMap(
            (jsonDecode(row['payload_json'] as String) as Map)
                .cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<List<QuizAttemptModel>> getAttemptsForSeries(String seriesId) async {
    final db = await database;
    final uid = _currentUserId;

    final rows = await db.query(
      'quiz_attempts',
      where: uid.isNotEmpty
          ? 'series_id = ? AND (user_id = ? OR user_id = ?)'
          : 'series_id = ?',
      whereArgs: uid.isNotEmpty ? [seriesId, uid, ''] : [seriesId],
      orderBy: 'attempt_number ASC, completed_at ASC',
    );

    debugPrint(
      '[QUIZ_LOCAL_DB] READ series attempts for seriesId=$seriesId: count=${rows.length}',
    );
    return rows
        .map(
          (row) => QuizAttemptModel.fromMap(
            (jsonDecode(row['payload_json'] as String) as Map)
                .cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<int> getNextAttemptNumber(String seriesId) async {
    final existing = await getAttemptsForSeries(seriesId);
    if (existing.isEmpty) return 1;
    final maxNum = existing
        .map((a) => a.attemptNumber)
        .fold<int>(0, (prev, curr) => curr > prev ? curr : prev);
    return maxNum + 1;
  }

  Future<void> addRevisionQuestion(RevisionQuestionModel item) async {
    final db = await database;
    final uid = item.userId.isNotEmpty ? item.userId : _currentUserId;

    await db.insert(
      'revision_questions',
      {
        'id': item.id,
        'user_id': uid,
        'question_id': item.questionId,
        'academic_topic': item.academicTopic,
        'payload_json': jsonEncode(item.toMap()),
        'added_at': item.addedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    debugPrint(
      '[QUIZ_LOCAL_DB] SAVED revision_question: questionId=${item.questionId}, '
      'topic="${item.academicTopic}", uid=$uid',
    );
  }

  Future<void> removeRevisionQuestion(String idOrQuestionId) async {
    final db = await database;
    final uid = _currentUserId;

    final deleted = await db.delete(
      'revision_questions',
      where: uid.isNotEmpty
          ? '(id = ? OR question_id = ?) AND (user_id = ? OR user_id = ?)'
          : '(id = ? OR question_id = ?)',
      whereArgs: uid.isNotEmpty
          ? [idOrQuestionId, idOrQuestionId, uid, '']
          : [idOrQuestionId, idOrQuestionId],
    );
    debugPrint(
      '[QUIZ_LOCAL_DB] REMOVED revision_question: key=$idOrQuestionId, rowsDeleted=$deleted',
    );
  }

  Future<List<RevisionQuestionModel>> getRevisionList() async {
    final db = await database;
    final uid = _currentUserId;

    final rows = await db.query(
      'revision_questions',
      where: uid.isNotEmpty ? '(user_id = ? OR user_id = ?)' : null,
      whereArgs: uid.isNotEmpty ? [uid, ''] : null,
      orderBy: 'added_at DESC',
    );

    debugPrint(
      '[QUIZ_LOCAL_DB] READ revision_questions: count=${rows.length}, uid=$uid',
    );
    return rows
        .map(
          (row) => RevisionQuestionModel.fromMap(
            (jsonDecode(row['payload_json'] as String) as Map)
                .cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<List<TopicPerformanceModel>> getWeakTopics({int limit = 10}) async {
    final db = await database;
    final uid = _currentUserId;

    final rows = await db.query(
      'topic_performance',
      where: uid.isNotEmpty
          ? 'incorrect_count > 0 AND (user_id = ? OR user_id = ?)'
          : 'incorrect_count > 0',
      whereArgs: uid.isNotEmpty ? [uid, ''] : null,
      orderBy: 'incorrect_count DESC, last_mistake_at DESC',
      limit: limit,
    );

    final topics = rows.map((row) => TopicPerformanceModel.fromMap({
      'topic': row['topic'],
      'knowledgeDomain': row['knowledge_domain'],
      'totalAnswered': row['total_answered'],
      'correctCount': row['correct_count'],
      'incorrectCount': row['incorrect_count'],
      'lastMistakeAt': row['last_mistake_at'],
      'lastUpdatedAt': row['last_updated_at'],
    })).toList();
    debugPrint(
      '[QUIZ_LOCAL_DB] READ weak_topics: count=${topics.length} -> '
      '${topics.map((t) => '${t.topic}(missed=${t.incorrectCount})').join(', ')}',
    );
    return topics;
  }

  Future<int> getTotalEarnedXpLocally() async {
    final attempts = await getAllAttempts(limit: 500);
    return attempts.fold<int>(0, (total, a) => total + a.xpEarned);
  }
}
