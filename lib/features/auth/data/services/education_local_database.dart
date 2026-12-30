import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/education_models.dart';

class EducationLocalDatabase {
  static const String _dbName = 'quizio_education.db';
  static const int _dbVersion = 3;
  static const String _seedAssetPath = 'assets/data/egypt_education_seed.json';

  Database? _database;
  Future<void>? _initFuture;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final directory = await getApplicationDocumentsDirectory();
    final dbPath = p.join(directory.path, _dbName);
    debugPrint('[EDUCATION_LOCAL_DB] Opening SQLite db at: $dbPath');

    _database = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE education_meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_grade_systems (
            id TEXT PRIMARY KEY,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_grades (
            id TEXT PRIMARY KEY,
            grade_system_id TEXT NOT NULL,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            sort_order INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_academic_year_systems (
            id TEXT PRIMARY KEY,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_academic_years (
            id TEXT PRIMARY KEY,
            year_system_id TEXT NOT NULL,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            sort_order INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_schools (
            id TEXT PRIMARY KEY,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            school_domain TEXT,
            category TEXT NOT NULL,
            system_type TEXT NOT NULL,
            governorate TEXT NOT NULL,
            is_fixed_top INTEGER NOT NULL DEFAULT 0,
            sort_order INTEGER NOT NULL DEFAULT 999,
            grade_system_id TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'approved',
            is_custom INTEGER NOT NULL DEFAULT 0,
            submitted_by TEXT,
            sync_state TEXT NOT NULL DEFAULT 'synced',
            normalized_en TEXT NOT NULL,
            normalized_ar TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_universities (
            id TEXT PRIMARY KEY,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            type TEXT NOT NULL,
            governorate TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'approved',
            is_custom INTEGER NOT NULL DEFAULT 0,
            submitted_by TEXT,
            sync_state TEXT NOT NULL DEFAULT 'synced',
            normalized_en TEXT NOT NULL,
            normalized_ar TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_faculties (
            id TEXT PRIMARY KEY,
            university_id TEXT NOT NULL,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            faculty_type TEXT NOT NULL,
            academic_year_system_id TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'approved',
            is_custom INTEGER NOT NULL DEFAULT 0,
            submitted_by TEXT,
            sync_state TEXT NOT NULL DEFAULT 'synced',
            normalized_en TEXT NOT NULL,
            normalized_ar TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE education_departments (
            id TEXT PRIMARY KEY,
            faculty_id TEXT NOT NULL,
            university_id TEXT NOT NULL,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'approved',
            is_custom INTEGER NOT NULL DEFAULT 0,
            submitted_by TEXT,
            sync_state TEXT NOT NULL DEFAULT 'synced',
            normalized_en TEXT NOT NULL,
            normalized_ar TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_schools_order ON education_schools(is_fixed_top DESC, sort_order ASC)',
        );
        await db.execute(
          'CREATE INDEX idx_faculties_univ ON education_faculties(university_id)',
        );
        await db.execute(
          'CREATE INDEX idx_departments_fac ON education_departments(faculty_id)',
        );
        await db.execute(
          'CREATE INDEX idx_grades_sys ON education_grades(grade_system_id, sort_order)',
        );
        await db.execute(
          'CREATE INDEX idx_years_sys ON education_academic_years(year_system_id, sort_order)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          final columns = await db.rawQuery(
            'PRAGMA table_info(education_schools)',
          );
          final hasSchoolDomain = columns.any(
            (col) => col['name']?.toString() == 'school_domain',
          );
          if (!hasSchoolDomain) {
            await db.execute(
              'ALTER TABLE education_schools ADD COLUMN school_domain TEXT',
            );
          }
        }
        if (oldVersion < 3) {
          await _restoreBundledSchoolDomains(db);
        }
      },
    );

    return _database!;
  }

  Future<void> ensureSeeded() {
    return _initFuture ??= _seedFromBundleIfNeeded();
  }

  Future<void> _seedFromBundleIfNeeded() async {
    final db = await database;
    final metaRows = await db.query(
      'education_meta',
      where: 'key = ?',
      whereArgs: ['seed_version'],
      limit: 1,
    );
    final countRow = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM education_universities',
    );
    final univCount = (countRow.first['cnt'] as num?)?.toInt() ?? 0;

    final rawJson = await rootBundle.loadString(_seedAssetPath);
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final bundleVersion = (decoded['catalogVersion'] as num?)?.toInt() ?? 1;
    final storedVersion = metaRows.isNotEmpty
        ? int.tryParse(metaRows.first['value'].toString()) ?? 0
        : 0;

    if (storedVersion >= bundleVersion && univCount > 0) {
      return;
    }

    debugPrint(
      '[EDUCATION_LOCAL_DB] Seeding local SQLite catalog v$bundleVersion...',
    );
    final batch = db.batch();

    final gradeSystems = decoded['gradeSystems'] as List<dynamic>? ?? const [];
    for (final rawGs in gradeSystems) {
      final gs = (rawGs as Map).cast<String, dynamic>();
      final gsId = gs['id'].toString();
      batch.insert('education_grade_systems', {
        'id': gsId,
        'name_en': gs['nameEn'].toString(),
        'name_ar': gs['nameAr'].toString(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final grades = gs['grades'] as List<dynamic>? ?? const [];
      for (final rawGrade in grades) {
        final grade = (rawGrade as Map).cast<String, dynamic>();
        batch.insert('education_grades', {
          'id': grade['id'].toString(),
          'grade_system_id': gsId,
          'name_en': grade['nameEn'].toString(),
          'name_ar': grade['nameAr'].toString(),
          'sort_order': (grade['sortOrder'] as num?)?.toInt() ?? 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    final yearSystems =
        decoded['academicYearSystems'] as List<dynamic>? ?? const [];
    for (final rawYs in yearSystems) {
      final ys = (rawYs as Map).cast<String, dynamic>();
      final ysId = ys['id'].toString();
      batch.insert('education_academic_year_systems', {
        'id': ysId,
        'name_en': ys['nameEn'].toString(),
        'name_ar': ys['nameAr'].toString(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final years = ys['years'] as List<dynamic>? ?? const [];
      for (final rawYear in years) {
        final year = (rawYear as Map).cast<String, dynamic>();
        batch.insert('education_academic_years', {
          'id': year['id'].toString(),
          'year_system_id': ysId,
          'name_en': year['nameEn'].toString(),
          'name_ar': year['nameAr'].toString(),
          'sort_order': (year['sortOrder'] as num?)?.toInt() ?? 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    final schools = decoded['schools'] as List<dynamic>? ?? const [];
    for (final rawSchool in schools) {
      final school = EducationSchool.fromMap(
        (rawSchool as Map).cast<String, dynamic>(),
      );
      batch.insert(
        'education_schools',
        school.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    final universities = decoded['universities'] as List<dynamic>? ?? const [];
    for (final rawUniv in universities) {
      final univ = EducationUniversity.fromMap(
        (rawUniv as Map).cast<String, dynamic>(),
      );
      batch.insert(
        'education_universities',
        univ.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final faculties = decoded['faculties'] as List<dynamic>? ?? const [];
    for (final rawFac in faculties) {
      final fac = EducationFaculty.fromMap(
        (rawFac as Map).cast<String, dynamic>(),
      );
      batch.insert(
        'education_faculties',
        fac.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final departments = decoded['departments'] as List<dynamic>? ?? const [];
    for (final rawDep in departments) {
      final dep = EducationDepartment.fromMap(
        (rawDep as Map).cast<String, dynamic>(),
      );
      batch.insert(
        'education_departments',
        dep.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    batch.insert('education_meta', {
      'key': 'seed_version',
      'value': '$bundleVersion',
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await batch.commit(noResult: true);
    debugPrint(
      '[EDUCATION_LOCAL_DB] Seeded local SQLite catalog v$bundleVersion',
    );
  }

  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      'education_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value']?.toString();
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert('education_meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<EducationGradeSystem>> getGradeSystems() async {
    await ensureSeeded();
    final db = await database;
    final sysRows = await db.query('education_grade_systems');
    final gradeRows = await db.query(
      'education_grades',
      orderBy: 'sort_order ASC',
    );

    final gradesBySystem = <String, List<EducationGradeOption>>{};
    for (final row in gradeRows) {
      final option = EducationGradeOption(
        id: row['id'].toString(),
        gradeSystemId: row['grade_system_id'].toString(),
        nameEn: row['name_en'].toString(),
        nameAr: row['name_ar'].toString(),
        sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      );
      gradesBySystem.putIfAbsent(option.gradeSystemId, () => []).add(option);
    }

    return sysRows.map((row) {
      final id = row['id'].toString();
      return EducationGradeSystem(
        id: id,
        nameEn: row['name_en'].toString(),
        nameAr: row['name_ar'].toString(),
        grades: gradesBySystem[id] ?? const [],
      );
    }).toList();
  }

  Future<List<EducationGradeOption>> getGradesForSystem(
    String gradeSystemId,
  ) async {
    await ensureSeeded();
    final db = await database;
    final rows = await db.query(
      'education_grades',
      where: 'grade_system_id = ?',
      whereArgs: [gradeSystemId],
      orderBy: 'sort_order ASC',
    );
    return rows
        .map(
          (row) => EducationGradeOption(
            id: row['id'].toString(),
            gradeSystemId: row['grade_system_id'].toString(),
            nameEn: row['name_en'].toString(),
            nameAr: row['name_ar'].toString(),
            sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
  }

  Future<List<EducationAcademicYearOption>> getAcademicYearsForSystem(
    String yearSystemId,
  ) async {
    await ensureSeeded();
    final db = await database;
    final rows = await db.query(
      'education_academic_years',
      where: 'year_system_id = ?',
      whereArgs: [yearSystemId],
      orderBy: 'sort_order ASC',
    );
    return rows
        .map(
          (row) => EducationAcademicYearOption(
            id: row['id'].toString(),
            yearSystemId: row['year_system_id'].toString(),
            nameEn: row['name_en'].toString(),
            nameAr: row['name_ar'].toString(),
            sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
  }

  Future<List<EducationSchool>> getSchools() async {
    await ensureSeeded();
    final db = await database;
    final rows = await db.query(
      'education_schools',
      where: "status != 'rejected'",
      orderBy: 'is_fixed_top DESC, sort_order ASC, name_en COLLATE NOCASE ASC',
    );
    return rows.map((r) => EducationSchool.fromMap(r)).toList();
  }

  Future<List<EducationUniversity>> getUniversities() async {
    await ensureSeeded();
    final db = await database;
    final rows = await db.query(
      'education_universities',
      where: "status != 'rejected'",
      orderBy: 'is_custom ASC, name_en COLLATE NOCASE ASC',
    );
    return rows.map((r) => EducationUniversity.fromMap(r)).toList();
  }

  Future<List<EducationFaculty>> getFacultiesForUniversity(
    String universityId,
  ) async {
    await ensureSeeded();
    final db = await database;
    final rows = await db.query(
      'education_faculties',
      where: "university_id = ? AND status != 'rejected'",
      whereArgs: [universityId],
      orderBy: 'is_custom ASC, name_en COLLATE NOCASE ASC',
    );
    return rows.map((r) => EducationFaculty.fromMap(r)).toList();
  }

  Future<List<EducationDepartment>> getDepartmentsForFaculty(
    String facultyId,
  ) async {
    await ensureSeeded();
    final db = await database;
    final rows = await db.query(
      'education_departments',
      where: "faculty_id = ? AND status != 'rejected'",
      whereArgs: [facultyId],
      orderBy: 'is_custom ASC, name_en COLLATE NOCASE ASC',
    );
    return rows.map((r) => EducationDepartment.fromMap(r)).toList();
  }

  Future<EducationSchool?> findDuplicateSchool(
    String nameEn,
    String nameAr,
  ) async {
    await ensureSeeded();
    final db = await database;
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);
    final rows = await db.query(
      'education_schools',
      where: "(normalized_en != '' AND normalized_en = ?) OR (normalized_ar != '' AND normalized_ar = ?)",
      whereArgs: [normEn, normAr],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return EducationSchool.fromMap(rows.first);
  }

  Future<EducationUniversity?> findDuplicateUniversity(
    String nameEn,
    String nameAr,
  ) async {
    await ensureSeeded();
    final db = await database;
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);
    final rows = await db.query(
      'education_universities',
      where: "(normalized_en != '' AND normalized_en = ?) OR (normalized_ar != '' AND normalized_ar = ?)",
      whereArgs: [normEn, normAr],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return EducationUniversity.fromMap(rows.first);
  }

  Future<EducationFaculty?> findDuplicateFaculty(
    String universityId,
    String nameEn,
    String nameAr,
  ) async {
    await ensureSeeded();
    final db = await database;
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);
    final rows = await db.query(
      'education_faculties',
      where: "university_id = ? AND ((normalized_en != '' AND normalized_en = ?) OR (normalized_ar != '' AND normalized_ar = ?))",
      whereArgs: [universityId, normEn, normAr],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return EducationFaculty.fromMap(rows.first);
  }

  Future<EducationDepartment?> findDuplicateDepartment(
    String facultyId,
    String nameEn,
    String nameAr,
  ) async {
    await ensureSeeded();
    final db = await database;
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);
    final rows = await db.query(
      'education_departments',
      where: "faculty_id = ? AND ((normalized_en != '' AND normalized_en = ?) OR (normalized_ar != '' AND normalized_ar = ?))",
      whereArgs: [facultyId, normEn, normAr],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return EducationDepartment.fromMap(rows.first);
  }

  Future<void> upsertSchool(EducationSchool school) async {
    await ensureSeeded();
    final db = await database;
    final row = await _withPreservedSchoolDomain(db, school);
    await db.insert(
      'education_schools',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertUniversity(EducationUniversity university) async {
    await ensureSeeded();
    final db = await database;
    await db.insert(
      'education_universities',
      university.toDbRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertFaculty(EducationFaculty faculty) async {
    await ensureSeeded();
    final db = await database;
    await db.insert(
      'education_faculties',
      faculty.toDbRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertDepartment(EducationDepartment department) async {
    await ensureSeeded();
    final db = await database;
    await db.insert(
      'education_departments',
      department.toDbRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertSchoolsBatch(List<EducationSchool> items) async {
    if (items.isEmpty) return;
    final db = await database;
    final existingDomains = await _loadExistingSchoolDomains(db);
    final batch = db.batch();
    for (final item in items) {
      final row = item.toDbRow();
      final incomingDomain = (row['school_domain'] as String?)?.trim() ?? '';
      if (incomingDomain.isEmpty && existingDomains.containsKey(item.id)) {
        row['school_domain'] = existingDomains[item.id];
      }
      batch.insert(
        'education_schools',
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Map<String, String>> _loadExistingSchoolDomains(Database db) async {
    final rows = await db.query(
      'education_schools',
      columns: ['id', 'school_domain'],
      where: "school_domain IS NOT NULL AND TRIM(school_domain) != ''",
    );
    final map = <String, String>{};
    for (final row in rows) {
      final id = row['id']?.toString() ?? '';
      final domain = row['school_domain']?.toString().trim() ?? '';
      if (id.isNotEmpty && domain.isNotEmpty) {
        map[id] = domain;
      }
    }
    return map;
  }

  Future<Map<String, dynamic>> _withPreservedSchoolDomain(
    Database db,
    EducationSchool school,
  ) async {
    final row = school.toDbRow();
    final incomingDomain = (row['school_domain'] as String?)?.trim() ?? '';
    if (incomingDomain.isNotEmpty) return row;

    final existing = await db.query(
      'education_schools',
      columns: ['school_domain'],
      where: "id = ? AND school_domain IS NOT NULL AND TRIM(school_domain) != ''",
      whereArgs: [school.id],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      row['school_domain'] = existing.first['school_domain']?.toString().trim();
    }
    return row;
  }

  Future<void> _restoreBundledSchoolDomains(Database db) async {
    try {
      final rawJson = await rootBundle.loadString(_seedAssetPath);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final schools = decoded['schools'] as List<dynamic>? ?? const [];
      final batch = db.batch();
      for (final rawSchool in schools) {
        final school = EducationSchool.fromMap(
          (rawSchool as Map).cast<String, dynamic>(),
        );
        final domain = school.schoolDomain?.trim() ?? '';
        if (domain.isEmpty) continue;
        batch.update(
          'education_schools',
          {'school_domain': domain},
          where:
              "id = ? AND (school_domain IS NULL OR TRIM(school_domain) = '')",
          whereArgs: [school.id],
        );
      }
      await batch.commit(noResult: true);
      debugPrint('[EDUCATION_LOCAL_DB] Restored bundled school domains');
    } catch (e) {
      debugPrint('[EDUCATION_LOCAL_DB] Failed restoring school domains: $e');
    }
  }

  Future<void> upsertUniversitiesBatch(List<EducationUniversity> items) async {
    if (items.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'education_universities',
        item.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertFacultiesBatch(List<EducationFaculty> items) async {
    if (items.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'education_faculties',
        item.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertDepartmentsBatch(List<EducationDepartment> items) async {
    if (items.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'education_departments',
        item.toDbRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertGradeSystemsBatch(List<EducationGradeSystem> items) async {
    if (items.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final gs in items) {
      batch.insert('education_grade_systems', {
        'id': gs.id,
        'name_en': gs.nameEn,
        'name_ar': gs.nameAr,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      for (final g in gs.grades) {
        batch.insert('education_grades', {
          'id': g.id,
          'grade_system_id': gs.id,
          'name_en': g.nameEn,
          'name_ar': g.nameAr,
          'sort_order': g.sortOrder,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertAcademicYearSystemsBatch(
    List<Map<String, dynamic>> rawSystems,
  ) async {
    if (rawSystems.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final ys in rawSystems) {
      final ysId = ys['id'].toString();
      batch.insert('education_academic_year_systems', {
        'id': ysId,
        'name_en': (ys['nameEn'] ?? '').toString(),
        'name_ar': (ys['nameAr'] ?? '').toString(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final years = ys['years'] as List<dynamic>? ?? const [];
      for (final rawYear in years) {
        final year = (rawYear as Map).cast<String, dynamic>();
        batch.insert('education_academic_years', {
          'id': year['id'].toString(),
          'year_system_id': ysId,
          'name_en': (year['nameEn'] ?? '').toString(),
          'name_ar': (year['nameAr'] ?? '').toString(),
          'sort_order': (year['sortOrder'] as num?)?.toInt() ?? 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    await batch.commit(noResult: true);
  }

  Future<List<EducationSchool>> getPendingSyncSchools() async {
    final db = await database;
    final rows = await db.query(
      'education_schools',
      where: "sync_state = 'pending_upload'",
    );
    return rows.map((r) => EducationSchool.fromMap(r)).toList();
  }

  Future<List<EducationUniversity>> getPendingSyncUniversities() async {
    final db = await database;
    final rows = await db.query(
      'education_universities',
      where: "sync_state = 'pending_upload'",
    );
    return rows.map((r) => EducationUniversity.fromMap(r)).toList();
  }

  Future<List<EducationFaculty>> getPendingSyncFaculties() async {
    final db = await database;
    final rows = await db.query(
      'education_faculties',
      where: "sync_state = 'pending_upload'",
    );
    return rows.map((r) => EducationFaculty.fromMap(r)).toList();
  }

  Future<List<EducationDepartment>> getPendingSyncDepartments() async {
    final db = await database;
    final rows = await db.query(
      'education_departments',
      where: "sync_state = 'pending_upload'",
    );
    return rows.map((r) => EducationDepartment.fromMap(r)).toList();
  }

  Future<void> markSynced(String table, String id) async {
    final db = await database;
    await db.update(
      table,
      {'sync_state': 'synced'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
