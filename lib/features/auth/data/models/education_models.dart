import 'package:equatable/equatable.dart';

enum EducationStatus {
  schoolStudent('school_student'),
  universityStudent('university_student'),
  graduated('graduated');

  final String code;
  const EducationStatus(this.code);

  static EducationStatus? fromCode(String? code) {
    if (code == null) return null;
    for (final value in EducationStatus.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}

enum EducationApprovalStatus {
  approved('approved'),
  pending('pending'),
  rejected('rejected');

  final String code;
  const EducationApprovalStatus(this.code);

  static EducationApprovalStatus fromCode(String? code) {
    for (final value in EducationApprovalStatus.values) {
      if (value.code == code) return value;
    }
    return EducationApprovalStatus.approved;
  }
}

abstract class EducationNormalizer {
  static String normalizeEn(String input) {
    return input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String normalizeAr(String input) {
    return input
        .trim()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
  }

  static String localizedDisplay({
    required String nameEn,
    required String nameAr,
    required bool isArabic,
  }) {
    final primary = isArabic ? nameAr.trim() : nameEn.trim();
    final secondary = isArabic ? nameEn.trim() : nameAr.trim();
    return primary.isNotEmpty ? primary : secondary;
  }

  static String? localizedSecondary({
    required String nameEn,
    required String nameAr,
    required bool isArabic,
  }) {
    final primary = isArabic ? nameAr.trim() : nameEn.trim();
    final secondary = isArabic ? nameEn.trim() : nameAr.trim();
    if (primary.isEmpty || secondary.isEmpty || primary == secondary) {
      return null;
    }
    return secondary;
  }
}

class EducationGradeOption extends Equatable {
  final String id;
  final String gradeSystemId;
  final String nameEn;
  final String nameAr;
  final int sortOrder;

  const EducationGradeOption({
    required this.id,
    required this.gradeSystemId,
    required this.nameEn,
    required this.nameAr,
    required this.sortOrder,
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  factory EducationGradeOption.fromMap(
    Map<String, dynamic> map, {
    String? gradeSystemId,
  }) {
    return EducationGradeOption(
      id: (map['id'] ?? '').toString(),
      gradeSystemId:
          gradeSystemId ?? (map['gradeSystemId'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? '').toString(),
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'gradeSystemId': gradeSystemId,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'sortOrder': sortOrder,
      };

  @override
  List<Object?> get props => [id, gradeSystemId, nameEn, nameAr, sortOrder];
}

class EducationGradeSystem extends Equatable {
  final String id;
  final String nameEn;
  final String nameAr;
  final List<EducationGradeOption> grades;

  const EducationGradeSystem({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.grades,
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  factory EducationGradeSystem.fromMap(Map<String, dynamic> map) {
    final id = (map['id'] ?? '').toString();
    final rawGrades = map['grades'] as List<dynamic>? ?? const [];
    final grades = rawGrades
        .whereType<Map>()
        .map(
          (g) => EducationGradeOption.fromMap(
            g.cast<String, dynamic>(),
            gradeSystemId: id,
          ),
        )
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return EducationGradeSystem(
      id: id,
      nameEn: (map['nameEn'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? '').toString(),
      grades: grades,
    );
  }

  @override
  List<Object?> get props => [id, nameEn, nameAr, grades];
}

class EducationAcademicYearOption extends Equatable {
  final String id;
  final String yearSystemId;
  final String nameEn;
  final String nameAr;
  final int sortOrder;

  const EducationAcademicYearOption({
    required this.id,
    required this.yearSystemId,
    required this.nameEn,
    required this.nameAr,
    required this.sortOrder,
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  factory EducationAcademicYearOption.fromMap(
    Map<String, dynamic> map, {
    String? yearSystemId,
  }) {
    return EducationAcademicYearOption(
      id: (map['id'] ?? '').toString(),
      yearSystemId: yearSystemId ?? (map['yearSystemId'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? '').toString(),
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'yearSystemId': yearSystemId,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'sortOrder': sortOrder,
      };

  @override
  List<Object?> get props => [id, yearSystemId, nameEn, nameAr, sortOrder];
}

class EducationSchool extends Equatable {
  final String id;
  final String nameEn;
  final String nameAr;
  final String? schoolDomain;
  final String category;
  final String systemType;
  final String governorate;
  final bool isFixedTop;
  final int sortOrder;
  final String gradeSystemId;
  final EducationApprovalStatus status;
  final bool isCustom;
  final String? submittedBy;
  final String syncState;
  final String updatedAt;

  const EducationSchool({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    this.schoolDomain,
    required this.category,
    required this.systemType,
    this.governorate = '',
    this.isFixedTop = false,
    this.sortOrder = 999,
    required this.gradeSystemId,
    this.status = EducationApprovalStatus.approved,
    this.isCustom = false,
    this.submittedBy,
    this.syncState = 'synced',
    this.updatedAt = '',
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  String? secondaryName(bool isArabic) => EducationNormalizer.localizedSecondary(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  bool get isPending => status == EducationApprovalStatus.pending;

  factory EducationSchool.fromMap(
    Map<String, dynamic> map, {
    String? syncState,
  }) {
    final rawDomain = (map['schoolDomain'] ?? map['school_domain'])?.toString().trim();
    return EducationSchool(
      id: (map['id'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? map['name_en'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? map['name_ar'] ?? '').toString(),
      schoolDomain: (rawDomain != null && rawDomain.isNotEmpty) ? rawDomain : null,
      category: (map['category'] ?? 'custom').toString(),
      systemType: (map['systemType'] ?? map['system_type'] ?? 'custom').toString(),
      governorate: (map['governorate'] ?? '').toString(),
      isFixedTop: _toBool(map['isFixedTop'] ?? map['is_fixed_top']),
      sortOrder: (map['sortOrder'] ?? map['sort_order'] as num?)?.toInt() ?? 999,
      gradeSystemId:
          (map['gradeSystemId'] ?? map['grade_system_id'] ?? 'general_secondary_3')
              .toString(),
      status: EducationApprovalStatus.fromCode(map['status']?.toString()),
      isCustom: _toBool(map['isCustom'] ?? map['is_custom']),
      submittedBy: (map['submittedBy'] ?? map['submitted_by'])?.toString(),
      syncState: syncState ?? (map['sync_state'] ?? 'synced').toString(),
      updatedAt: (map['updatedAt'] ?? map['updated_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'schoolDomain': schoolDomain,
        'category': category,
        'systemType': systemType,
        'governorate': governorate,
        'isFixedTop': isFixedTop,
        'sortOrder': sortOrder,
        'gradeSystemId': gradeSystemId,
        'status': status.code,
        'isCustom': isCustom,
        'submittedBy': submittedBy,
        'normalizedEn': EducationNormalizer.normalizeEn(nameEn),
        'normalizedAr': EducationNormalizer.normalizeAr(nameAr),
        'updatedAt': updatedAt,
      };

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'name_en': nameEn,
        'name_ar': nameAr,
        'school_domain': schoolDomain,
        'category': category,
        'system_type': systemType,
        'governorate': governorate,
        'is_fixed_top': isFixedTop ? 1 : 0,
        'sort_order': sortOrder,
        'grade_system_id': gradeSystemId,
        'status': status.code,
        'is_custom': isCustom ? 1 : 0,
        'submitted_by': submittedBy,
        'sync_state': syncState,
        'normalized_en': EducationNormalizer.normalizeEn(nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(nameAr),
        'updated_at': updatedAt,
      };

  @override
  List<Object?> get props => [
        id,
        nameEn,
        nameAr,
        schoolDomain,
        category,
        systemType,
        governorate,
        isFixedTop,
        sortOrder,
        gradeSystemId,
        status,
        isCustom,
        submittedBy,
        syncState,
        updatedAt,
      ];
}

class EducationUniversity extends Equatable {
  final String id;
  final String nameEn;
  final String nameAr;
  final String type;
  final String governorate;
  final EducationApprovalStatus status;
  final bool isCustom;
  final String? submittedBy;
  final String syncState;
  final String updatedAt;

  const EducationUniversity({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    this.type = 'custom',
    this.governorate = '',
    this.status = EducationApprovalStatus.approved,
    this.isCustom = false,
    this.submittedBy,
    this.syncState = 'synced',
    this.updatedAt = '',
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  String? secondaryName(bool isArabic) => EducationNormalizer.localizedSecondary(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  bool get isPending => status == EducationApprovalStatus.pending;

  factory EducationUniversity.fromMap(
    Map<String, dynamic> map, {
    String? syncState,
  }) {
    return EducationUniversity(
      id: (map['id'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? map['name_en'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? map['name_ar'] ?? '').toString(),
      type: (map['type'] ?? 'custom').toString(),
      governorate: (map['governorate'] ?? '').toString(),
      status: EducationApprovalStatus.fromCode(map['status']?.toString()),
      isCustom: _toBool(map['isCustom'] ?? map['is_custom']),
      submittedBy: (map['submittedBy'] ?? map['submitted_by'])?.toString(),
      syncState: syncState ?? (map['sync_state'] ?? 'synced').toString(),
      updatedAt: (map['updatedAt'] ?? map['updated_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'type': type,
        'governorate': governorate,
        'status': status.code,
        'isCustom': isCustom,
        'submittedBy': submittedBy,
        'normalizedEn': EducationNormalizer.normalizeEn(nameEn),
        'normalizedAr': EducationNormalizer.normalizeAr(nameAr),
        'updatedAt': updatedAt,
      };

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'name_en': nameEn,
        'name_ar': nameAr,
        'type': type,
        'governorate': governorate,
        'status': status.code,
        'is_custom': isCustom ? 1 : 0,
        'submitted_by': submittedBy,
        'sync_state': syncState,
        'normalized_en': EducationNormalizer.normalizeEn(nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(nameAr),
        'updated_at': updatedAt,
      };

  @override
  List<Object?> get props => [
        id,
        nameEn,
        nameAr,
        type,
        governorate,
        status,
        isCustom,
        submittedBy,
        syncState,
        updatedAt,
      ];
}

class EducationFaculty extends Equatable {
  final String id;
  final String universityId;
  final String nameEn;
  final String nameAr;
  final String facultyType;
  final String academicYearSystemId;
  final EducationApprovalStatus status;
  final bool isCustom;
  final String? submittedBy;
  final String syncState;
  final String updatedAt;

  const EducationFaculty({
    required this.id,
    required this.universityId,
    required this.nameEn,
    required this.nameAr,
    this.facultyType = 'custom',
    this.academicYearSystemId = 'years_4',
    this.status = EducationApprovalStatus.approved,
    this.isCustom = false,
    this.submittedBy,
    this.syncState = 'synced',
    this.updatedAt = '',
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  String? secondaryName(bool isArabic) => EducationNormalizer.localizedSecondary(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  bool get isPending => status == EducationApprovalStatus.pending;

  factory EducationFaculty.fromMap(
    Map<String, dynamic> map, {
    String? syncState,
  }) {
    return EducationFaculty(
      id: (map['id'] ?? '').toString(),
      universityId: (map['universityId'] ?? map['university_id'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? map['name_en'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? map['name_ar'] ?? '').toString(),
      facultyType: (map['facultyType'] ?? map['faculty_type'] ?? 'custom').toString(),
      academicYearSystemId: (map['academicYearSystemId'] ??
              map['academic_year_system_id'] ??
              'years_4')
          .toString(),
      status: EducationApprovalStatus.fromCode(map['status']?.toString()),
      isCustom: _toBool(map['isCustom'] ?? map['is_custom']),
      submittedBy: (map['submittedBy'] ?? map['submitted_by'])?.toString(),
      syncState: syncState ?? (map['sync_state'] ?? 'synced').toString(),
      updatedAt: (map['updatedAt'] ?? map['updated_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'universityId': universityId,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'facultyType': facultyType,
        'academicYearSystemId': academicYearSystemId,
        'status': status.code,
        'isCustom': isCustom,
        'submittedBy': submittedBy,
        'normalizedEn': EducationNormalizer.normalizeEn(nameEn),
        'normalizedAr': EducationNormalizer.normalizeAr(nameAr),
        'updatedAt': updatedAt,
      };

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'university_id': universityId,
        'name_en': nameEn,
        'name_ar': nameAr,
        'faculty_type': facultyType,
        'academic_year_system_id': academicYearSystemId,
        'status': status.code,
        'is_custom': isCustom ? 1 : 0,
        'submitted_by': submittedBy,
        'sync_state': syncState,
        'normalized_en': EducationNormalizer.normalizeEn(nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(nameAr),
        'updated_at': updatedAt,
      };

  @override
  List<Object?> get props => [
        id,
        universityId,
        nameEn,
        nameAr,
        facultyType,
        academicYearSystemId,
        status,
        isCustom,
        submittedBy,
        syncState,
        updatedAt,
      ];
}

class EducationDepartment extends Equatable {
  final String id;
  final String facultyId;
  final String universityId;
  final String nameEn;
  final String nameAr;
  final EducationApprovalStatus status;
  final bool isCustom;
  final String? submittedBy;
  final String syncState;
  final String updatedAt;

  const EducationDepartment({
    required this.id,
    required this.facultyId,
    required this.universityId,
    required this.nameEn,
    required this.nameAr,
    this.status = EducationApprovalStatus.approved,
    this.isCustom = false,
    this.submittedBy,
    this.syncState = 'synced',
    this.updatedAt = '',
  });

  String localizedName(bool isArabic) => EducationNormalizer.localizedDisplay(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  String? secondaryName(bool isArabic) => EducationNormalizer.localizedSecondary(
        nameEn: nameEn,
        nameAr: nameAr,
        isArabic: isArabic,
      );

  bool get isPending => status == EducationApprovalStatus.pending;

  factory EducationDepartment.fromMap(
    Map<String, dynamic> map, {
    String? syncState,
  }) {
    return EducationDepartment(
      id: (map['id'] ?? '').toString(),
      facultyId: (map['facultyId'] ?? map['faculty_id'] ?? '').toString(),
      universityId: (map['universityId'] ?? map['university_id'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? map['name_en'] ?? '').toString(),
      nameAr: (map['nameAr'] ?? map['name_ar'] ?? '').toString(),
      status: EducationApprovalStatus.fromCode(map['status']?.toString()),
      isCustom: _toBool(map['isCustom'] ?? map['is_custom']),
      submittedBy: (map['submittedBy'] ?? map['submitted_by'])?.toString(),
      syncState: syncState ?? (map['sync_state'] ?? 'synced').toString(),
      updatedAt: (map['updatedAt'] ?? map['updated_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'facultyId': facultyId,
        'universityId': universityId,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'status': status.code,
        'isCustom': isCustom,
        'submittedBy': submittedBy,
        'normalizedEn': EducationNormalizer.normalizeEn(nameEn),
        'normalizedAr': EducationNormalizer.normalizeAr(nameAr),
        'updatedAt': updatedAt,
      };

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'faculty_id': facultyId,
        'university_id': universityId,
        'name_en': nameEn,
        'name_ar': nameAr,
        'status': status.code,
        'is_custom': isCustom ? 1 : 0,
        'submitted_by': submittedBy,
        'sync_state': syncState,
        'normalized_en': EducationNormalizer.normalizeEn(nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(nameAr),
        'updated_at': updatedAt,
      };

  @override
  List<Object?> get props => [
        id,
        facultyId,
        universityId,
        nameEn,
        nameAr,
        status,
        isCustom,
        submittedBy,
        syncState,
        updatedAt,
      ];
}

class EducationSelection extends Equatable {
  final EducationStatus status;
  final EducationSchool? school;
  final EducationGradeOption? grade;
  final EducationUniversity? university;
  final EducationFaculty? faculty;
  final EducationDepartment? department;
  final EducationAcademicYearOption? academicYear;
  final int? graduationYear;

  const EducationSelection({
    required this.status,
    this.school,
    this.grade,
    this.university,
    this.faculty,
    this.department,
    this.academicYear,
    this.graduationYear,
  });

  bool get isComplete {
    switch (status) {
      case EducationStatus.schoolStudent:
        return school != null && grade != null;
      case EducationStatus.universityStudent:
        return university != null &&
            faculty != null &&
            department != null &&
            academicYear != null;
      case EducationStatus.graduated:
        return university != null &&
            faculty != null &&
            department != null &&
            graduationYear != null;
    }
  }

  String get educationalLevelLabel {
    switch (status) {
      case EducationStatus.schoolStudent:
        return 'School Student';
      case EducationStatus.universityStudent:
        return 'University Student';
      case EducationStatus.graduated:
        return 'Graduated';
    }
  }

  String resolvedUniversityOrSchoolName(bool isArabic) {
    switch (status) {
      case EducationStatus.schoolStudent:
        return school?.localizedName(isArabic) ?? '';
      case EducationStatus.universityStudent:
      case EducationStatus.graduated:
        return university?.localizedName(isArabic) ?? '';
    }
  }

  String buildAcademicTrack({required bool isArabic}) {
    switch (status) {
      case EducationStatus.schoolStudent:
        final parts = [
          school?.localizedName(isArabic),
          grade?.localizedName(isArabic),
        ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();
        return parts.join(' • ');
      case EducationStatus.universityStudent:
        final parts = [
          university?.localizedName(isArabic),
          faculty?.localizedName(isArabic),
          department?.localizedName(isArabic),
          academicYear?.localizedName(isArabic),
        ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();
        return parts.join(' • ');
      case EducationStatus.graduated:
        final gradLabel = graduationYear != null
            ? (isArabic ? 'خريج $graduationYear' : 'Class of $graduationYear')
            : null;
        final parts = [
          university?.localizedName(isArabic),
          faculty?.localizedName(isArabic),
          department?.localizedName(isArabic),
          gradLabel,
        ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();
        return parts.join(' • ');
    }
  }

  EducationSelection copyWith({
    EducationStatus? status,
    EducationSchool? school,
    bool clearSchool = false,
    EducationGradeOption? grade,
    bool clearGrade = false,
    EducationUniversity? university,
    bool clearUniversity = false,
    EducationFaculty? faculty,
    bool clearFaculty = false,
    EducationDepartment? department,
    bool clearDepartment = false,
    EducationAcademicYearOption? academicYear,
    bool clearAcademicYear = false,
    int? graduationYear,
    bool clearGraduationYear = false,
  }) {
    return EducationSelection(
      status: status ?? this.status,
      school: clearSchool ? null : (school ?? this.school),
      grade: clearGrade ? null : (grade ?? this.grade),
      university: clearUniversity ? null : (university ?? this.university),
      faculty: clearFaculty ? null : (faculty ?? this.faculty),
      department: clearDepartment ? null : (department ?? this.department),
      academicYear:
          clearAcademicYear ? null : (academicYear ?? this.academicYear),
      graduationYear:
          clearGraduationYear ? null : (graduationYear ?? this.graduationYear),
    );
  }

  @override
  List<Object?> get props => [
        status,
        school,
        grade,
        university,
        faculty,
        department,
        academicYear,
        graduationYear,
      ];
}

class DuplicateEducationEntryException implements Exception {
  final String messageKey;
  final dynamic existingEntry;

  const DuplicateEducationEntryException({
    required this.messageKey,
    this.existingEntry,
  });

  @override
  String toString() => messageKey;
}

bool _toBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v.toLowerCase() == 'true' || v == '1';
  return false;
}
