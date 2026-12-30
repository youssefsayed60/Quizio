import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../../core/supabase/supabase_db.dart';
import '../models/education_models.dart';

class EducationRemoteService {
  static const int _batchSize = 500;
  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;

  EducationRemoteService({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
  }) : _injectedAuth = auth,
       _injectedSupabase = supabase;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;

  String? get currentUserId {
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  /// Returns `true` when Supabase already contains the catalog metadata for
  /// [expectedVersion] and at least one university row.
  Future<bool> isRemoteCatalogSeeded(int expectedVersion) async {
    final meta = await fetchCatalogMeta();
    final remoteVersion = (meta?['catalog_version'] as num?)?.toInt() ?? 0;
    if (remoteVersion < expectedVersion) return false;

    final existingUniv = await _db
        .from(SupabaseTables.educationUniversities)
        .select('id')
        .limit(1)
        .maybeSingle();
    return existingUniv != null;
  }

  /// Uploads the full `egypt_education_seed.json` catalog to Supabase in
  /// foreign-key-safe order using chunked upserts.
  Future<void> uploadSeedCatalog(Map<String, dynamic> decodedSeed) async {
    final bundleVersion = (decodedSeed['catalogVersion'] as num?)?.toInt() ?? 1;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final gradeSystemsRaw =
        decodedSeed['gradeSystems'] as List<dynamic>? ?? const [];
    final gradeSystemRows = <Map<String, dynamic>>[];
    final gradeRows = <Map<String, dynamic>>[];
    for (final rawGs in gradeSystemsRaw) {
      final gs = (rawGs as Map).cast<String, dynamic>();
      final gsId = gs['id'].toString();
      gradeSystemRows.add({
        'id': gsId,
        'name_en': (gs['nameEn'] ?? '').toString(),
        'name_ar': (gs['nameAr'] ?? '').toString(),
      });
      final grades = gs['grades'] as List<dynamic>? ?? const [];
      for (final rawGrade in grades) {
        final grade = (rawGrade as Map).cast<String, dynamic>();
        gradeRows.add({
          'id': grade['id'].toString(),
          'grade_system_id': gsId,
          'name_en': (grade['nameEn'] ?? '').toString(),
          'name_ar': (grade['nameAr'] ?? '').toString(),
          'sort_order': (grade['sortOrder'] as num?)?.toInt() ?? 0,
        });
      }
    }

    final yearSystemsRaw =
        decodedSeed['academicYearSystems'] as List<dynamic>? ?? const [];
    final yearSystemRows = <Map<String, dynamic>>[];
    final yearRows = <Map<String, dynamic>>[];
    for (final rawYs in yearSystemsRaw) {
      final ys = (rawYs as Map).cast<String, dynamic>();
      final ysId = ys['id'].toString();
      yearSystemRows.add({
        'id': ysId,
        'name_en': (ys['nameEn'] ?? '').toString(),
        'name_ar': (ys['nameAr'] ?? '').toString(),
      });
      final years = ys['years'] as List<dynamic>? ?? const [];
      for (final rawYear in years) {
        final year = (rawYear as Map).cast<String, dynamic>();
        yearRows.add({
          'id': year['id'].toString(),
          'year_system_id': ysId,
          'name_en': (year['nameEn'] ?? '').toString(),
          'name_ar': (year['nameAr'] ?? '').toString(),
          'sort_order': (year['sortOrder'] as num?)?.toInt() ?? 0,
        });
      }
    }

    final schoolsRaw = decodedSeed['schools'] as List<dynamic>? ?? const [];
    final schoolRows = schoolsRaw.map((raw) {
      final school = EducationSchool.fromMap((raw as Map).cast<String, dynamic>());
      return {
        'id': school.id,
        'name_en': school.nameEn,
        'name_ar': school.nameAr,
        'school_domain': school.schoolDomain,
        'category': school.category,
        'system_type': school.systemType,
        'governorate': school.governorate,
        'is_fixed_top': school.isFixedTop,
        'sort_order': school.sortOrder,
        'grade_system_id': school.gradeSystemId,
        'status': school.status.code,
        'is_custom': school.isCustom,
        'submitted_by': school.submittedBy,
        'normalized_en': EducationNormalizer.normalizeEn(school.nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(school.nameAr),
        'updated_at': school.updatedAt.isNotEmpty ? school.updatedAt : nowIso,
      };
    }).toList();

    final univsRaw =
        decodedSeed['universities'] as List<dynamic>? ?? const [];
    final univRows = univsRaw.map((raw) {
      final univ = EducationUniversity.fromMap(
        (raw as Map).cast<String, dynamic>(),
      );
      return {
        'id': univ.id,
        'name_en': univ.nameEn,
        'name_ar': univ.nameAr,
        'type': univ.type,
        'governorate': univ.governorate,
        'status': univ.status.code,
        'is_custom': univ.isCustom,
        'submitted_by': univ.submittedBy,
        'normalized_en': EducationNormalizer.normalizeEn(univ.nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(univ.nameAr),
        'updated_at': univ.updatedAt.isNotEmpty ? univ.updatedAt : nowIso,
      };
    }).toList();

    final facultiesRaw =
        decodedSeed['faculties'] as List<dynamic>? ?? const [];
    final facultyRows = facultiesRaw.map((raw) {
      final fac = EducationFaculty.fromMap((raw as Map).cast<String, dynamic>());
      return {
        'id': fac.id,
        'university_id': fac.universityId,
        'name_en': fac.nameEn,
        'name_ar': fac.nameAr,
        'faculty_type': fac.facultyType,
        'academic_year_system_id': fac.academicYearSystemId,
        'status': fac.status.code,
        'is_custom': fac.isCustom,
        'submitted_by': fac.submittedBy,
        'normalized_en': EducationNormalizer.normalizeEn(fac.nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(fac.nameAr),
        'updated_at': fac.updatedAt.isNotEmpty ? fac.updatedAt : nowIso,
      };
    }).toList();

    final departmentsRaw =
        decodedSeed['departments'] as List<dynamic>? ?? const [];
    final departmentRows = departmentsRaw.map((raw) {
      final dept = EducationDepartment.fromMap(
        (raw as Map).cast<String, dynamic>(),
      );
      return {
        'id': dept.id,
        'faculty_id': dept.facultyId,
        'university_id': dept.universityId,
        'name_en': dept.nameEn,
        'name_ar': dept.nameAr,
        'status': dept.status.code,
        'is_custom': dept.isCustom,
        'submitted_by': dept.submittedBy,
        'normalized_en': EducationNormalizer.normalizeEn(dept.nameEn),
        'normalized_ar': EducationNormalizer.normalizeAr(dept.nameAr),
        'updated_at': dept.updatedAt.isNotEmpty ? dept.updatedAt : nowIso,
      };
    }).toList();

    debugPrint(
      '[EDUCATION_REMOTE] Uploading Egypt seed catalog v$bundleVersion to Supabase '
      '(schools=${schoolRows.length}, univs=${univRows.length}, '
      'faculties=${facultyRows.length}, depts=${departmentRows.length})...',
    );

    await _upsertInChunks(SupabaseTables.educationGradeSystems, gradeSystemRows);
    await _upsertInChunks(SupabaseTables.educationGrades, gradeRows);
    await _upsertInChunks(
      SupabaseTables.educationAcademicYearSystems,
      yearSystemRows,
    );
    await _upsertInChunks(SupabaseTables.educationAcademicYears, yearRows);
    await _upsertInChunks(
      SupabaseTables.educationSchools,
      schoolRows,
      ignoreDuplicates: true,
    );
    await _upsertInChunks(
      SupabaseTables.educationUniversities,
      univRows,
      ignoreDuplicates: true,
    );
    await _upsertInChunks(
      SupabaseTables.educationFaculties,
      facultyRows,
      ignoreDuplicates: true,
    );
    await _upsertInChunks(
      SupabaseTables.educationDepartments,
      departmentRows,
      ignoreDuplicates: true,
    );

    await _db.from(SupabaseTables.educationMeta).upsert({
      'key': 'catalog',
      'catalog_version': bundleVersion,
      'sources': decodedSeed['sources'] ?? const [],
      'payload': {
        'updatedAt': decodedSeed['updatedAt'],
        'seededAt': nowIso,
      },
      'updated_at': nowIso,
    }, onConflict: 'key');

    debugPrint(
      '[EDUCATION_REMOTE] Completed Egypt seed catalog v$bundleVersion upload to Supabase.',
    );
  }

  Future<void> _upsertInChunks(
    String table,
    List<Map<String, dynamic>> rows, {
    bool ignoreDuplicates = false,
  }) async {
    if (rows.isEmpty) return;
    for (var i = 0; i < rows.length; i += _batchSize) {
      final end = (i + _batchSize > rows.length) ? rows.length : i + _batchSize;
      await _db
          .from(table)
          .upsert(
            rows.sublist(i, end),
            onConflict: 'id',
            ignoreDuplicates: ignoreDuplicates,
          );
    }
  }

  Future<Map<String, dynamic>?> fetchCatalogMeta() async {
    final row = await _db
        .from(SupabaseTables.educationMeta)
        .select()
        .eq('key', 'catalog')
        .maybeSingle();
    return row;
  }

  Future<List<EducationGradeSystem>> fetchGradeSystems() async {
    final sysRows = await _db
        .from(SupabaseTables.educationGradeSystems)
        .select();
    final gradeRows = await _db
        .from(SupabaseTables.educationGrades)
        .select()
        .order('sort_order', ascending: true);

    final gradesBySystem = <String, List<Map<String, dynamic>>>{};
    for (final g in (gradeRows as List).cast<Map<String, dynamic>>()) {
      final sysId = (g['grade_system_id'] ?? '').toString();
      gradesBySystem.putIfAbsent(sysId, () => []).add({
        'id': g['id'],
        'gradeSystemId': sysId,
        'nameEn': g['name_en'],
        'nameAr': g['name_ar'],
        'sortOrder': g['sort_order'],
      });
    }

    return (sysRows as List).cast<Map<String, dynamic>>().map((sys) {
      final id = (sys['id'] ?? '').toString();
      return EducationGradeSystem.fromMap({
        'id': id,
        'nameEn': sys['name_en'],
        'nameAr': sys['name_ar'],
        'grades': gradesBySystem[id] ?? const [],
      });
    }).toList();
  }

  Future<List<Map<String, dynamic>>> fetchAcademicYearSystems() async {
    final sysRows = await _db
        .from(SupabaseTables.educationAcademicYearSystems)
        .select();
    final yearRows = await _db
        .from(SupabaseTables.educationAcademicYears)
        .select()
        .order('sort_order', ascending: true);

    final yearsBySystem = <String, List<Map<String, dynamic>>>{};
    for (final y in (yearRows as List).cast<Map<String, dynamic>>()) {
      final sysId = (y['year_system_id'] ?? '').toString();
      yearsBySystem.putIfAbsent(sysId, () => []).add({
        'id': y['id'],
        'yearSystemId': sysId,
        'nameEn': y['name_en'],
        'nameAr': y['name_ar'],
        'sortOrder': y['sort_order'],
      });
    }

    return (sysRows as List).cast<Map<String, dynamic>>().map((sys) {
      final id = (sys['id'] ?? '').toString();
      return {
        'id': id,
        'nameEn': sys['name_en'],
        'nameAr': sys['name_ar'],
        'years': yearsBySystem[id] ?? const [],
      };
    }).toList();
  }

  Future<List<EducationSchool>> fetchApprovedSchools() async {
    final rows = await _db
        .from(SupabaseTables.educationSchools)
        .select()
        .eq('status', 'approved');
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => EducationSchool.fromMap(r))
        .toList();
  }

  Future<List<EducationUniversity>> fetchApprovedUniversities() async {
    final rows = await _db
        .from(SupabaseTables.educationUniversities)
        .select()
        .eq('status', 'approved');
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => EducationUniversity.fromMap(r))
        .toList();
  }

  Future<List<EducationFaculty>> fetchApprovedFacultiesForUniversity(
    String universityId,
  ) async {
    final rows = await _db
        .from(SupabaseTables.educationFaculties)
        .select()
        .eq('university_id', universityId)
        .eq('status', 'approved');
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => EducationFaculty.fromMap(r))
        .toList();
  }

  Future<List<EducationDepartment>> fetchApprovedDepartmentsForFaculty(
    String facultyId,
  ) async {
    final rows = await _db
        .from(SupabaseTables.educationDepartments)
        .select()
        .eq('faculty_id', facultyId)
        .eq('status', 'approved');
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => EducationDepartment.fromMap(r))
        .toList();
  }

  Future<EducationSchool?> findRemoteSchoolDuplicate(
    String nameEn,
    String nameAr,
  ) async {
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);

    if (normEn.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationSchools)
          .select()
          .eq('normalized_en', normEn)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationSchool.fromMap(row);
    }
    if (normAr.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationSchools)
          .select()
          .eq('normalized_ar', normAr)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationSchool.fromMap(row);
    }
    return null;
  }

  Future<EducationUniversity?> findRemoteUniversityDuplicate(
    String nameEn,
    String nameAr,
  ) async {
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);

    if (normEn.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationUniversities)
          .select()
          .eq('normalized_en', normEn)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationUniversity.fromMap(row);
    }
    if (normAr.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationUniversities)
          .select()
          .eq('normalized_ar', normAr)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationUniversity.fromMap(row);
    }
    return null;
  }

  Future<EducationFaculty?> findRemoteFacultyDuplicate(
    String universityId,
    String nameEn,
    String nameAr,
  ) async {
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);

    if (normEn.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationFaculties)
          .select()
          .eq('university_id', universityId)
          .eq('normalized_en', normEn)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationFaculty.fromMap(row);
    }
    if (normAr.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationFaculties)
          .select()
          .eq('university_id', universityId)
          .eq('normalized_ar', normAr)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationFaculty.fromMap(row);
    }
    return null;
  }

  Future<EducationDepartment?> findRemoteDepartmentDuplicate(
    String facultyId,
    String nameEn,
    String nameAr,
  ) async {
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);

    if (normEn.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationDepartments)
          .select()
          .eq('faculty_id', facultyId)
          .eq('normalized_en', normEn)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationDepartment.fromMap(row);
    }
    if (normAr.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.educationDepartments)
          .select()
          .eq('faculty_id', facultyId)
          .eq('normalized_ar', normAr)
          .limit(1)
          .maybeSingle();
      if (row != null) return EducationDepartment.fromMap(row);
    }
    return null;
  }

  Future<void> submitSchool(EducationSchool school) async {
    final row = {
      'id': school.id,
      'name_en': school.nameEn,
      'name_ar': school.nameAr,
      'school_domain': school.schoolDomain,
      'category': school.category,
      'system_type': school.systemType,
      'governorate': school.governorate,
      'is_fixed_top': school.isFixedTop,
      'sort_order': school.sortOrder,
      'grade_system_id': school.gradeSystemId,
      'status': school.status.code,
      'is_custom': school.isCustom,
      'submitted_by': school.submittedBy,
      'normalized_en': EducationNormalizer.normalizeEn(school.nameEn),
      'normalized_ar': EducationNormalizer.normalizeAr(school.nameAr),
      'updated_at': school.updatedAt.isNotEmpty
          ? school.updatedAt
          : DateTime.now().toUtc().toIso8601String(),
    };
    await _db
        .from(SupabaseTables.educationSchools)
        .upsert(row, onConflict: 'id');
    await _recordSubmission(
      entityType: 'school',
      entityId: school.id,
      payload: school.toFirestoreMap(),
    );
    debugPrint('[EDUCATION_REMOTE] Submitted custom school: ${school.id}');
  }

  Future<void> submitUniversity(EducationUniversity university) async {
    final row = {
      'id': university.id,
      'name_en': university.nameEn,
      'name_ar': university.nameAr,
      'type': university.type,
      'governorate': university.governorate,
      'status': university.status.code,
      'is_custom': university.isCustom,
      'submitted_by': university.submittedBy,
      'normalized_en': EducationNormalizer.normalizeEn(university.nameEn),
      'normalized_ar': EducationNormalizer.normalizeAr(university.nameAr),
      'updated_at': university.updatedAt.isNotEmpty
          ? university.updatedAt
          : DateTime.now().toUtc().toIso8601String(),
    };
    await _db
        .from(SupabaseTables.educationUniversities)
        .upsert(row, onConflict: 'id');
    await _recordSubmission(
      entityType: 'university',
      entityId: university.id,
      payload: university.toFirestoreMap(),
    );
    debugPrint(
      '[EDUCATION_REMOTE] Submitted custom university: ${university.id}',
    );
  }

  Future<void> submitFaculty(EducationFaculty faculty) async {
    final row = {
      'id': faculty.id,
      'university_id': faculty.universityId,
      'name_en': faculty.nameEn,
      'name_ar': faculty.nameAr,
      'faculty_type': faculty.facultyType,
      'academic_year_system_id': faculty.academicYearSystemId,
      'status': faculty.status.code,
      'is_custom': faculty.isCustom,
      'submitted_by': faculty.submittedBy,
      'normalized_en': EducationNormalizer.normalizeEn(faculty.nameEn),
      'normalized_ar': EducationNormalizer.normalizeAr(faculty.nameAr),
      'updated_at': faculty.updatedAt.isNotEmpty
          ? faculty.updatedAt
          : DateTime.now().toUtc().toIso8601String(),
    };
    await _db
        .from(SupabaseTables.educationFaculties)
        .upsert(row, onConflict: 'id');
    await _recordSubmission(
      entityType: 'faculty',
      entityId: faculty.id,
      payload: faculty.toFirestoreMap(),
    );
    debugPrint('[EDUCATION_REMOTE] Submitted custom faculty: ${faculty.id}');
  }

  Future<void> submitDepartment(EducationDepartment department) async {
    final row = {
      'id': department.id,
      'faculty_id': department.facultyId,
      'university_id': department.universityId,
      'name_en': department.nameEn,
      'name_ar': department.nameAr,
      'status': department.status.code,
      'is_custom': department.isCustom,
      'submitted_by': department.submittedBy,
      'normalized_en': EducationNormalizer.normalizeEn(department.nameEn),
      'normalized_ar': EducationNormalizer.normalizeAr(department.nameAr),
      'updated_at': department.updatedAt.isNotEmpty
          ? department.updatedAt
          : DateTime.now().toUtc().toIso8601String(),
    };
    await _db
        .from(SupabaseTables.educationDepartments)
        .upsert(row, onConflict: 'id');
    await _recordSubmission(
      entityType: 'department',
      entityId: department.id,
      payload: department.toFirestoreMap(),
    );
    debugPrint(
      '[EDUCATION_REMOTE] Submitted custom department: ${department.id}',
    );
  }

  Future<void> _recordSubmission({
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
  }) async {
    await _db.from(SupabaseTables.educationSubmissions).upsert({
      'entity_id': entityId,
      'entity_type': entityType,
      'status': 'pending',
      'submitted_by': currentUserId,
      'submitted_at': DateTime.now().toUtc().toIso8601String(),
      'payload': payload,
    }, onConflict: 'entity_id');
  }

  Future<List<EducationSchool>> fetchUserPendingSchools(String uid) async {
    if (uid.isEmpty) return const [];
    final rows = await _db
        .from(SupabaseTables.educationSchools)
        .select()
        .eq('submitted_by', uid);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => EducationSchool.fromMap(r))
        .toList();
  }

  Future<List<EducationUniversity>> fetchUserPendingUniversities(
    String uid,
  ) async {
    if (uid.isEmpty) return const [];
    final rows = await _db
        .from(SupabaseTables.educationUniversities)
        .select()
        .eq('submitted_by', uid);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => EducationUniversity.fromMap(r))
        .toList();
  }
}
