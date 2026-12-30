import 'package:equatable/equatable.dart';

import '../../../auth/data/models/education_models.dart';
import '../../../upload/data/models/generated_quiz_model.dart';

/// Academic community scope derived from the user's profile.
enum CommunityScopeType {
  school('school'),
  university('university');

  final String code;
  const CommunityScopeType(this.code);

  static CommunityScopeType fromCode(String? raw) {
    if (raw?.toLowerCase() == 'school') {
      return CommunityScopeType.school;
    }
    return CommunityScopeType.university;
  }
}

/// Resolved community identity & metadata for a user document.
class UserCommunityProfile extends Equatable {
  final String uid;
  final CommunityScopeType scopeType;
  final String? schoolDomain;
  final String? schoolId;
  final String? schoolNameEn;
  final String? schoolNameAr;
  final String? universityId;
  final String? universityNameEn;
  final String? universityNameAr;
  final String? facultyId;
  final String? facultyNameEn;
  final String? facultyNameAr;
  final String? departmentId;
  final String? departmentNameEn;
  final String? departmentNameAr;
  final String displayName;
  final String? photoUrl;
  final int xp;

  const UserCommunityProfile({
    required this.uid,
    required this.scopeType,
    this.schoolDomain,
    this.schoolId,
    this.schoolNameEn,
    this.schoolNameAr,
    this.universityId,
    this.universityNameEn,
    this.universityNameAr,
    this.facultyId,
    this.facultyNameEn,
    this.facultyNameAr,
    this.departmentId,
    this.departmentNameEn,
    this.departmentNameAr,
    this.displayName = 'Student',
    this.photoUrl,
    this.xp = 0,
  });

  bool get isSchool => scopeType == CommunityScopeType.school;
  bool get isUniversity => scopeType == CommunityScopeType.university;

  static String normalizeToken(String? value) {
    if (value == null) return '';
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String? _clean(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Deterministic matching key:
  /// - School: matches by normalized `schoolDomain` when present, otherwise by
  ///   `schoolId` / school name.
  /// - University: matches by university + college (faculty) + major (department).
  String get communityKey {
    if (isSchool) {
      final domain = normalizeToken(schoolDomain);
      if (domain.isNotEmpty) return 'school_domain:$domain';
      final sId = normalizeToken(schoolId);
      if (sId.isNotEmpty) return 'school_id:$sId';
      final sName = normalizeToken(schoolNameEn ?? schoolNameAr);
      if (sName.isNotEmpty) return 'school_name:$sName';
      return '';
    }

    final u = normalizeToken(universityId).isNotEmpty
        ? normalizeToken(universityId)
        : normalizeToken(universityNameEn ?? universityNameAr);
    final f = normalizeToken(facultyId).isNotEmpty
        ? normalizeToken(facultyId)
        : normalizeToken(facultyNameEn ?? facultyNameAr);
    final d = normalizeToken(departmentId).isNotEmpty
        ? normalizeToken(departmentId)
        : normalizeToken(departmentNameEn ?? departmentNameAr);

    if (u.isEmpty || f.isEmpty || d.isEmpty) {
      return '';
    }
    return 'univ:$u|$f|$d';
  }

  bool get hasCommunityTarget => communityKey.isNotEmpty;

  String localizedScopeLabel({required bool isArabic}) {
    if (isSchool) {
      final domain = schoolDomain?.trim() ?? '';
      if (domain.isNotEmpty) return domain;
      return EducationNormalizer.localizedDisplay(
        nameEn: schoolNameEn ?? '',
        nameAr: schoolNameAr ?? '',
        isArabic: isArabic,
      );
    }

    final univ = EducationNormalizer.localizedDisplay(
      nameEn: universityNameEn ?? '',
      nameAr: universityNameAr ?? '',
      isArabic: isArabic,
    );
    final fac = EducationNormalizer.localizedDisplay(
      nameEn: facultyNameEn ?? '',
      nameAr: facultyNameAr ?? '',
      isArabic: isArabic,
    );
    final dep = EducationNormalizer.localizedDisplay(
      nameEn: departmentNameEn ?? '',
      nameAr: departmentNameAr ?? '',
      isArabic: isArabic,
    );

    return [
      univ,
      fac,
      dep,
    ].where((e) => e.trim().isNotEmpty).join(' • ');
  }

  bool matchesQuiz(
    GeneratedQuizModel quiz, {
    UserCommunityProfile? ownerProfile,
  }) {
    if (!quiz.isPublic || !hasCommunityTarget) return false;

    final quizScope = normalizeToken(quiz.communityScopeType);
    if (quizScope.isNotEmpty && quizScope != scopeType.code) {
      return false;
    }
    if (ownerProfile != null && ownerProfile.scopeType != scopeType) {
      return false;
    }

    if (isSchool) {
      final myDomain = normalizeToken(schoolDomain);
      final resolvedQuizDomain = resolveQuizSchoolDomain(
        quiz,
        ownerProfile: ownerProfile,
      );

      if (myDomain.isNotEmpty) {
        // Match strictly by schoolDomain so all branches of the same school
        // share one community regardless of individual branch schoolName/schoolId.
        return resolvedQuizDomain.isNotEmpty &&
            myDomain == resolvedQuizDomain;
      }

      if (resolvedQuizDomain.isNotEmpty) {
        return false;
      }

      final quizKey = normalizeToken(quiz.communityKey);
      if (quizKey.isNotEmpty && quizKey == communityKey) {
        return true;
      }

      final mySchoolId = normalizeToken(schoolId);
      final quizSchoolId = normalizeToken(quiz.schoolId);
      if (mySchoolId.isNotEmpty && quizSchoolId.isNotEmpty) {
        return mySchoolId == quizSchoolId;
      }

      if (ownerProfile != null && ownerProfile.hasCommunityTarget) {
        return ownerProfile.communityKey == communityKey;
      }
      return false;
    }

    final quizKey = normalizeToken(quiz.communityKey);
    if (quizKey.isNotEmpty) {
      return quizKey == communityKey;
    }

    final myU = normalizeToken(universityId);
    final myF = normalizeToken(facultyId);
    final myD = normalizeToken(departmentId);
    final quizU = normalizeToken(quiz.universityId);
    final quizF = normalizeToken(quiz.facultyId);
    final quizD = normalizeToken(quiz.departmentId);
    if (myU.isNotEmpty &&
        myF.isNotEmpty &&
        myD.isNotEmpty &&
        quizU.isNotEmpty &&
        quizF.isNotEmpty &&
        quizD.isNotEmpty) {
      return myU == quizU && myF == quizF && myD == quizD;
    }

    if (ownerProfile != null && ownerProfile.hasCommunityTarget) {
      return ownerProfile.communityKey == communityKey;
    }
    return false;
  }

  static String resolveQuizSchoolDomain(
    GeneratedQuizModel quiz, {
    UserCommunityProfile? ownerProfile,
  }) {
    final direct = normalizeToken(quiz.schoolDomain);
    if (direct.isNotEmpty) return direct;

    final quizKey = normalizeToken(quiz.communityKey);
    if (quizKey.startsWith('school_domain:')) {
      final fromKey = quizKey.substring('school_domain:'.length).trim();
      if (fromKey.isNotEmpty) return fromKey;
    }

    return normalizeToken(ownerProfile?.schoolDomain);
  }

  static EducationSchool? findMatchingSchool(
    List<EducationSchool> schools, {
    String? schoolId,
    String? schoolNameEn,
    String? schoolNameAr,
  }) {
    final cleanId = _clean(schoolId);
    if (cleanId != null) {
      for (final school in schools) {
        if (school.id == cleanId) return school;
      }
    }

    final candidates = [schoolNameEn, schoolNameAr]
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (candidates.isEmpty) return null;

    for (final raw in candidates) {
      final normEn = EducationNormalizer.normalizeEn(raw);
      final normAr = EducationNormalizer.normalizeAr(raw);
      for (final school in schools) {
        if (normEn.isNotEmpty &&
            EducationNormalizer.normalizeEn(school.nameEn) == normEn) {
          return school;
        }
        if (normAr.isNotEmpty &&
            EducationNormalizer.normalizeAr(school.nameAr) == normAr) {
          return school;
        }
      }
    }
    return null;
  }

  UserCommunityProfile enrichWithSchools(List<EducationSchool> schools) {
    if (!isSchool || schools.isEmpty) return this;
    final hasDomain = schoolDomain != null && schoolDomain!.trim().isNotEmpty;
    final hasId = schoolId != null && schoolId!.trim().isNotEmpty;
    if (hasDomain && hasId) return this;

    final matched = findMatchingSchool(
      schools,
      schoolId: schoolId,
      schoolNameEn: schoolNameEn,
      schoolNameAr: schoolNameAr,
    );
    if (matched == null) return this;

    final resolvedDomain = hasDomain
        ? schoolDomain
        : ((matched.schoolDomain?.trim().isNotEmpty ?? false)
            ? matched.schoolDomain!.trim()
            : null);
    final resolvedId = hasId ? schoolId : matched.id;
    return copyWith(schoolDomain: resolvedDomain, schoolId: resolvedId);
  }

  UserCommunityProfile copyWith({
    String? schoolDomain,
    String? schoolId,
    String? displayName,
    String? photoUrl,
    int? xp,
  }) {
    return UserCommunityProfile(
      uid: uid,
      scopeType: scopeType,
      schoolDomain: schoolDomain ?? this.schoolDomain,
      schoolId: schoolId ?? this.schoolId,
      schoolNameEn: schoolNameEn,
      schoolNameAr: schoolNameAr,
      universityId: universityId,
      universityNameEn: universityNameEn,
      universityNameAr: universityNameAr,
      facultyId: facultyId,
      facultyNameEn: facultyNameEn,
      facultyNameAr: facultyNameAr,
      departmentId: departmentId,
      departmentNameEn: departmentNameEn,
      departmentNameAr: departmentNameAr,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      xp: xp ?? this.xp,
    );
  }

  factory UserCommunityProfile.fromUserMap(
    Map<String, dynamic>? map, {
    required String uid,
    String? fallbackName,
    String? fallbackPhotoUrl,
  }) {
    final data = map ?? const <String, dynamic>{};

    final educationStatus = _clean(data['educationStatus']) ?? '';
    final educationalLevel = (_clean(data['educationalLevel']) ?? '').toLowerCase();
    final schoolId = _clean(data['schoolId']);
    final schoolDomain =
        _clean(data['schoolDomain']) ?? _clean(data['school_domain']);
    final schoolNamePlain = _clean(data['schoolName']);
    final schoolNameEn = _clean(data['schoolNameEn']) ?? schoolNamePlain;
    final schoolNameAr = _clean(data['schoolNameAr']);

    final universityId = _clean(data['universityId']);
    var universityNameEn =
        _clean(data['universityNameEn']) ?? _clean(data['universityName']);
    final universityNameAr = _clean(data['universityNameAr']);
    final facultyId = _clean(data['facultyId']);
    var facultyNameEn = _clean(data['facultyNameEn']);
    final facultyNameAr = _clean(data['facultyNameAr']);
    final departmentId = _clean(data['departmentId']);
    var departmentNameEn = _clean(data['departmentNameEn']);
    final departmentNameAr = _clean(data['departmentNameAr']);

    // Legacy fallback: parse "Faculty • Department" from academicField if needed.
    if ((facultyNameEn == null || departmentNameEn == null) &&
        data['academicField'] is String) {
      final parts = (data['academicField'] as String)
          .split('•')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        facultyNameEn ??= parts[0];
        departmentNameEn ??= parts[1];
      }
    }

    final bool isSchoolUser;
    if (educationStatus == EducationStatus.schoolStudent.code) {
      isSchoolUser = true;
    } else if (educationStatus == EducationStatus.universityStudent.code ||
        educationStatus == EducationStatus.graduated.code) {
      isSchoolUser = false;
    } else if (schoolId != null ||
        schoolDomain != null ||
        schoolNameEn != null ||
        schoolNameAr != null ||
        schoolNamePlain != null ||
        educationalLevel.contains('school')) {
      isSchoolUser = true;
    } else {
      isSchoolUser = false;
    }

    if (isSchoolUser && schoolNameEn == null) {
      final legacySchool = _clean(data['universityName']);
      if (legacySchool != null &&
          legacySchool != 'Google Account' &&
          legacySchool != 'Apple Account' &&
          legacySchool != 'Not specified') {
        universityNameEn = legacySchool;
      }
    }

    final rawName = _clean(data['displayName']) ??
        _clean(data['name']) ??
        _clean(data['fullName']) ??
        _clean(data['username']) ??
        _clean(fallbackName) ??
        'Student';
    final resolvedPhoto =
        _clean(data['photoUrl']) ?? _clean(data['avatarUrl']) ?? _clean(fallbackPhotoUrl);
    final resolvedXp =
        (data['totalXp'] as num?)?.toInt() ?? (data['xp'] as num?)?.toInt() ?? 0;

    return UserCommunityProfile(
      uid: uid,
      scopeType:
          isSchoolUser ? CommunityScopeType.school : CommunityScopeType.university,
      schoolDomain: schoolDomain,
      schoolId: schoolId,
      schoolNameEn: schoolNameEn ?? (isSchoolUser ? universityNameEn : null),
      schoolNameAr: schoolNameAr,
      universityId: universityId,
      universityNameEn: universityNameEn,
      universityNameAr: universityNameAr,
      facultyId: facultyId,
      facultyNameEn: facultyNameEn,
      facultyNameAr: facultyNameAr,
      departmentId: departmentId,
      departmentNameEn: departmentNameEn,
      departmentNameAr: departmentNameAr,
      displayName: rawName,
      photoUrl: resolvedPhoto,
      xp: resolvedXp,
    );
  }

  @override
  List<Object?> get props => [
        uid,
        scopeType,
        schoolDomain,
        schoolId,
        schoolNameEn,
        schoolNameAr,
        universityId,
        universityNameEn,
        universityNameAr,
        facultyId,
        facultyNameEn,
        facultyNameAr,
        departmentId,
        departmentNameEn,
        departmentNameAr,
        displayName,
        photoUrl,
        xp,
      ];
}

/// A public quiz enriched with its creator's live display name, photo, and XP.
class CommunityQuizItem extends Equatable {
  final GeneratedQuizModel quiz;
  final String ownerName;
  final String? ownerPhotoUrl;
  final int ownerXp;
  final bool isOwnedByCurrentUser;

  const CommunityQuizItem({
    required this.quiz,
    required this.ownerName,
    this.ownerPhotoUrl,
    required this.ownerXp,
    this.isOwnedByCurrentUser = false,
  });

  @override
  List<Object?> get props => [
        quiz,
        ownerName,
        ownerPhotoUrl,
        ownerXp,
        isOwnedByCurrentUser,
      ];
}

class CommunityFeedResult extends Equatable {
  final UserCommunityProfile profile;
  final List<CommunityQuizItem> quizzes;
  final bool isProfileIncomplete;

  const CommunityFeedResult({
    required this.profile,
    required this.quizzes,
    this.isProfileIncomplete = false,
  });

  @override
  List<Object?> get props => [profile, quizzes, isProfileIncomplete];
}
