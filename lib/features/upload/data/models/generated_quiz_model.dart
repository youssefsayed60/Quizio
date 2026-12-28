import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'quiz_config_model.dart';

/// A single generated quiz question returned by Gemini and stored in Firestore.
class QuizQuestionModel extends Equatable {
  final String id;
  final QuizQuestionType type;
  final String question;
  final List<String> options;
  final int? correctOptionIndex;
  final String correctAnswer;
  final String explanation;
  final String? topicTag;
  final QuizDifficulty difficulty;

  const QuizQuestionModel({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    this.correctOptionIndex,
    this.topicTag,
  });

  factory QuizQuestionModel.fromMap(
    Map<String, dynamic> map, {
    String? fallbackId,
    QuizDifficulty? fallbackDifficulty,
  }) {
    final type = QuizQuestionType.fromString(map['type'] as String?);
    final options = (map['options'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    int? correctIndex = (map['correctOptionIndex'] as num?)?.toInt();
    var correctAnswer = (map['correctAnswer'] as String? ?? '').trim();

    if (type != QuizQuestionType.fillInBlank && options.isNotEmpty) {
      if (correctIndex == null ||
          correctIndex < 0 ||
          correctIndex >= options.length) {
        final matchIndex = options.indexWhere(
          (opt) => opt.toLowerCase() == correctAnswer.toLowerCase(),
        );
        correctIndex = matchIndex >= 0 ? matchIndex : 0;
      }
      if (correctAnswer.isEmpty) {
        correctAnswer = options[correctIndex];
      }
    } else if (type == QuizQuestionType.fillInBlank) {
      correctIndex = null;
    }

    return QuizQuestionModel(
      id: (map['id'] as String?)?.trim().isNotEmpty == true
          ? (map['id'] as String).trim()
          : (fallbackId ?? ''),
      type: type,
      question: (map['question'] as String? ?? '').trim(),
      options: options,
      correctOptionIndex: correctIndex,
      correctAnswer: correctAnswer,
      explanation: (map['explanation'] as String? ?? '').trim(),
      topicTag: (map['topicTag'] as String?)?.trim(),
      difficulty: map['difficulty'] != null
          ? QuizDifficulty.fromString(map['difficulty'] as String?)
          : (fallbackDifficulty ?? QuizDifficulty.medium),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.value,
      'question': question,
      'options': options,
      'correctOptionIndex': correctOptionIndex,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'topicTag': topicTag,
      'difficulty': difficulty.value,
    };
  }

  @override
  List<Object?> get props => [
        id,
        type,
        question,
        options,
        correctOptionIndex,
        correctAnswer,
        explanation,
        topicTag,
        difficulty,
      ];
}

/// Complete quiz generated from one or more uploaded documents.
class GeneratedQuizModel extends Equatable {
  final String id;
  final String seriesId;
  final String? parentQuizId;
  final String userId;
  final String title;
  final String knowledgeDomain;
  final String sourceFileName;
  final List<String> sourceFileNames;
  final List<String> sourceDocumentIds;
  final String? sourceExcerpt;
  final int sourceFileSizeBytes;
  final int sourceUnitCount;
  final QuizConfigModel config;
  final List<QuizQuestionModel> questions;
  final int creditsConsumed;
  final DateTime createdAt;
  final bool isPublic;
  final String? communityKey;
  final String? communityScopeType;
  final String? schoolDomain;
  final String? schoolId;
  final String? universityId;
  final String? facultyId;
  final String? departmentId;
  final String? ownerName;
  final String? ownerPhotoUrl;
  final int? ownerXp;

  const GeneratedQuizModel({
    required this.id,
    String? seriesId,
    this.parentQuizId,
    required this.userId,
    required this.title,
    required this.knowledgeDomain,
    required this.sourceFileName,
    this.sourceFileNames = const [],
    this.sourceDocumentIds = const [],
    this.sourceExcerpt,
    required this.sourceFileSizeBytes,
    required this.sourceUnitCount,
    required this.config,
    required this.questions,
    required this.creditsConsumed,
    required this.createdAt,
    this.isPublic = false,
    this.communityKey,
    this.communityScopeType,
    this.schoolDomain,
    this.schoolId,
    this.universityId,
    this.facultyId,
    this.departmentId,
    this.ownerName,
    this.ownerPhotoUrl,
    this.ownerXp,
  }) : seriesId = seriesId ?? id;

  int get questionCount => questions.length;

  int get estimatedMinutes => config.estimatedMinutes;

  GeneratedQuizModel copyWith({
    String? id,
    String? seriesId,
    String? parentQuizId,
    String? userId,
    String? title,
    String? knowledgeDomain,
    String? sourceFileName,
    List<String>? sourceFileNames,
    List<String>? sourceDocumentIds,
    String? sourceExcerpt,
    int? sourceFileSizeBytes,
    int? sourceUnitCount,
    QuizConfigModel? config,
    List<QuizQuestionModel>? questions,
    int? creditsConsumed,
    DateTime? createdAt,
    bool? isPublic,
    String? communityKey,
    String? communityScopeType,
    String? schoolDomain,
    String? schoolId,
    String? universityId,
    String? facultyId,
    String? departmentId,
    String? ownerName,
    String? ownerPhotoUrl,
    int? ownerXp,
  }) {
    return GeneratedQuizModel(
      id: id ?? this.id,
      seriesId: seriesId ?? this.seriesId,
      parentQuizId: parentQuizId ?? this.parentQuizId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      knowledgeDomain: knowledgeDomain ?? this.knowledgeDomain,
      sourceFileName: sourceFileName ?? this.sourceFileName,
      sourceFileNames: sourceFileNames ?? this.sourceFileNames,
      sourceDocumentIds: sourceDocumentIds ?? this.sourceDocumentIds,
      sourceExcerpt: sourceExcerpt ?? this.sourceExcerpt,
      sourceFileSizeBytes: sourceFileSizeBytes ?? this.sourceFileSizeBytes,
      sourceUnitCount: sourceUnitCount ?? this.sourceUnitCount,
      config: config ?? this.config,
      questions: questions ?? this.questions,
      creditsConsumed: creditsConsumed ?? this.creditsConsumed,
      createdAt: createdAt ?? this.createdAt,
      isPublic: isPublic ?? this.isPublic,
      communityKey: communityKey ?? this.communityKey,
      communityScopeType: communityScopeType ?? this.communityScopeType,
      schoolDomain: schoolDomain ?? this.schoolDomain,
      schoolId: schoolId ?? this.schoolId,
      universityId: universityId ?? this.universityId,
      facultyId: facultyId ?? this.facultyId,
      departmentId: departmentId ?? this.departmentId,
      ownerName: ownerName ?? this.ownerName,
      ownerPhotoUrl: ownerPhotoUrl ?? this.ownerPhotoUrl,
      ownerXp: ownerXp ?? this.ownerXp,
    );
  }

  Map<String, dynamic> toMap() {
    final resolvedNames = sourceFileNames.isNotEmpty
        ? sourceFileNames
        : (sourceFileName.isNotEmpty ? [sourceFileName] : const <String>[]);
    return {
      'id': id,
      'seriesId': seriesId,
      if (parentQuizId != null) 'parentQuizId': parentQuizId,
      'userId': userId,
      'title': title,
      'knowledgeDomain': knowledgeDomain,
      'sourceFileName': sourceFileName,
      'sourceFileNames': resolvedNames,
      if (sourceDocumentIds.isNotEmpty) 'sourceDocumentIds': sourceDocumentIds,
      if (sourceExcerpt != null && sourceExcerpt!.isNotEmpty)
        'sourceExcerpt': sourceExcerpt,
      'sourceFileSizeBytes': sourceFileSizeBytes,
      'sourceUnitCount': sourceUnitCount,
      'config': config.toMap(),
      'questions': questions.map((q) => q.toMap()).toList(),
      'creditsConsumed': creditsConsumed,
      'createdAt': Timestamp.fromDate(createdAt),
      'isPublic': isPublic,
      if (communityKey != null && communityKey!.isNotEmpty)
        'communityKey': communityKey,
      if (communityScopeType != null && communityScopeType!.isNotEmpty)
        'communityScopeType': communityScopeType,
      if (schoolDomain != null && schoolDomain!.isNotEmpty)
        'schoolDomain': schoolDomain,
      if (schoolId != null && schoolId!.isNotEmpty) 'schoolId': schoolId,
      if (universityId != null && universityId!.isNotEmpty)
        'universityId': universityId,
      if (facultyId != null && facultyId!.isNotEmpty) 'facultyId': facultyId,
      if (departmentId != null && departmentId!.isNotEmpty)
        'departmentId': departmentId,
      if (ownerName != null && ownerName!.isNotEmpty) 'ownerName': ownerName,
      if (ownerPhotoUrl != null && ownerPhotoUrl!.isNotEmpty)
        'ownerPhotoUrl': ownerPhotoUrl,
      if (ownerXp != null) 'ownerXp': ownerXp,
    };
  }

  factory GeneratedQuizModel.fromMap(Map<String, dynamic> map) {
    final configMap = (map['config'] as Map?)?.cast<String, dynamic>() ?? {};
    final config = QuizConfigModel.fromMap(configMap);

    final rawQuestions = map['questions'] as List<dynamic>? ?? const [];
    final questions = <QuizQuestionModel>[];
    for (var i = 0; i < rawQuestions.length; i++) {
      final item = (rawQuestions[i] as Map).cast<String, dynamic>();
      questions.add(
        QuizQuestionModel.fromMap(
          item,
          fallbackId: 'q_${i + 1}',
          fallbackDifficulty: config.difficulty,
        ),
      );
    }

    final rawCreatedAt = map['createdAt'];
    DateTime createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    final sourceFileName = map['sourceFileName'] as String? ?? '';
    final parsedFileNames = (map['sourceFileNames'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        (sourceFileName.isNotEmpty ? [sourceFileName] : const <String>[]);
    final parsedDocIds = (map['sourceDocumentIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    final id = map['id'] as String? ?? '';
    final rawSeriesId = map['seriesId'] as String?;

    return GeneratedQuizModel(
      id: id,
      seriesId: (rawSeriesId != null && rawSeriesId.isNotEmpty)
          ? rawSeriesId
          : id,
      parentQuizId: map['parentQuizId'] as String?,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? config.subjectTitle,
      knowledgeDomain:
          map['knowledgeDomain'] as String? ?? config.knowledgeDomain,
      sourceFileName: sourceFileName,
      sourceFileNames: parsedFileNames,
      sourceDocumentIds: parsedDocIds,
      sourceExcerpt: map['sourceExcerpt'] as String?,
      sourceFileSizeBytes: (map['sourceFileSizeBytes'] as num?)?.toInt() ?? 0,
      sourceUnitCount: (map['sourceUnitCount'] as num?)?.toInt() ?? 0,
      config: config,
      questions: questions,
      creditsConsumed: (map['creditsConsumed'] as num?)?.toInt() ?? 1,
      createdAt: createdAt,
      isPublic: map['isPublic'] as bool? ?? config.isPublic,
      communityKey: map['communityKey'] as String?,
      communityScopeType: map['communityScopeType'] as String?,
      schoolDomain: map['schoolDomain'] as String?,
      schoolId: map['schoolId'] as String?,
      universityId: map['universityId'] as String?,
      facultyId: map['facultyId'] as String?,
      departmentId: map['departmentId'] as String?,
      ownerName: map['ownerName'] as String?,
      ownerPhotoUrl: map['ownerPhotoUrl'] as String?,
      ownerXp: (map['ownerXp'] as num?)?.toInt(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        seriesId,
        parentQuizId,
        userId,
        title,
        knowledgeDomain,
        sourceFileName,
        sourceFileNames,
        sourceDocumentIds,
        sourceExcerpt,
        sourceFileSizeBytes,
        sourceUnitCount,
        config,
        questions,
        creditsConsumed,
        createdAt,
        isPublic,
        communityKey,
        communityScopeType,
        schoolDomain,
        schoolId,
        universityId,
        facultyId,
        departmentId,
        ownerName,
        ownerPhotoUrl,
        ownerXp,
      ];
}
