import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:uuid/uuid.dart';

import '../models/education_models.dart';
import '../services/education_local_database.dart';
import '../services/education_remote_service.dart';

class EducationRepository {
  static const String _seedAssetPath = 'assets/data/egypt_education_seed.json';
  static const String _remoteSeedMetaKey = 'supabase_seed_version';

  final EducationLocalDatabase localDb;
  final EducationRemoteService remoteService;
  final Uuid _uuid;

  bool _catalogSyncedThisSession = false;
  Future<void>? _remoteSeedInFlight;
  Future<void>? _syncInFlight;
  final Set<String> _syncedUniversitiesForFaculties = {};
  final Set<String> _syncedFacultiesForDepartments = {};

  EducationRepository({
    required this.localDb,
    required this.remoteService,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  EducationLocalDatabase get _localDb => localDb;
  EducationRemoteService get _remoteService => remoteService;

  Future<void> initialize() async {
    await _localDb.ensureSeeded();
    unawaited(syncAllPendingAndCatalog());
  }

  /// Ensures `egypt_education_seed.json` has been uploaded to Supabase once.
  /// Concurrent calls share the same in-flight future.
  Future<void> ensureRemoteCatalogSeeded() {
    return _remoteSeedInFlight ??= _runEnsureRemoteCatalogSeeded().whenComplete(
      () => _remoteSeedInFlight = null,
    );
  }

  Future<void> _runEnsureRemoteCatalogSeeded() async {
    try {
      await _localDb.ensureSeeded();
      final rawJson = await rootBundle.loadString(_seedAssetPath);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final bundleVersion = (decoded['catalogVersion'] as num?)?.toInt() ?? 1;

      final localRemoteVersion =
          int.tryParse((await _localDb.getMeta(_remoteSeedMetaKey)) ?? '') ?? 0;
      if (localRemoteVersion >= bundleVersion) {
        return;
      }

      final alreadySeededRemotely =
          await _remoteService.isRemoteCatalogSeeded(bundleVersion);
      if (!alreadySeededRemotely) {
        await _remoteService.uploadSeedCatalog(decoded);
      }

      await _localDb.setMeta(_remoteSeedMetaKey, '$bundleVersion');
      debugPrint(
        '[EDUCATION_REPO] Remote Egypt catalog v$bundleVersion confirmed in Supabase.',
      );
    } catch (e) {
      debugPrint('[EDUCATION_REPO] Remote seed check/upload warning: $e');
    }
  }

  Future<List<EducationGradeSystem>> getGradeSystems() {
    return _localDb.getGradeSystems();
  }

  Future<List<EducationGradeOption>> getGradesForSchool(
    EducationSchool school,
  ) {
    return _localDb.getGradesForSystem(school.gradeSystemId);
  }

  Future<List<EducationAcademicYearOption>> getAcademicYearsForFaculty(
    EducationFaculty faculty,
  ) {
    return _localDb.getAcademicYearsForSystem(faculty.academicYearSystemId);
  }

  Future<List<EducationSchool>> getSchools() async {
    await _localDb.ensureSeeded();
    if (!_catalogSyncedThisSession) {
      unawaited(syncAllPendingAndCatalog());
    }
    return _localDb.getSchools();
  }

  Future<List<EducationUniversity>> getUniversities() async {
    await _localDb.ensureSeeded();
    if (!_catalogSyncedThisSession) {
      unawaited(syncAllPendingAndCatalog());
    }
    return _localDb.getUniversities();
  }

  Future<List<EducationFaculty>> getFacultiesForUniversity(
    String universityId,
  ) async {
    await _localDb.ensureSeeded();
    if (!_syncedUniversitiesForFaculties.contains(universityId)) {
      _syncedUniversitiesForFaculties.add(universityId);
      unawaited(_syncRemoteFacultiesForUniversity(universityId));
    }
    return _localDb.getFacultiesForUniversity(universityId);
  }

  Future<List<EducationDepartment>> getDepartmentsForFaculty(
    String facultyId,
  ) async {
    await _localDb.ensureSeeded();
    if (!_syncedFacultiesForDepartments.contains(facultyId)) {
      _syncedFacultiesForDepartments.add(facultyId);
      unawaited(_syncRemoteDepartmentsForFaculty(facultyId));
    }
    return _localDb.getDepartmentsForFaculty(facultyId);
  }

  Future<EducationSchool> addCustomSchool({
    required String nameEn,
    required String nameAr,
    required String gradeSystemId,
    String? schoolDomain,
    String category = 'custom',
    String governorate = '',
  }) async {
    final cleanEn = nameEn.trim();
    final cleanAr = nameAr.trim();
    final cleanDomain = schoolDomain?.trim();
    final resolvedDomain =
        (cleanDomain != null && cleanDomain.isNotEmpty) ? cleanDomain : null;
    final resolvedEn = cleanEn.isNotEmpty ? cleanEn : cleanAr;
    final resolvedAr = cleanAr.isNotEmpty ? cleanAr : cleanEn;

    final localDup = await _localDb.findDuplicateSchool(resolvedEn, resolvedAr);
    if (localDup != null) {
      throw DuplicateEducationEntryException(
        messageKey: 'education.duplicate_entry',
        existingEntry: localDup,
      );
    }

    try {
      final remoteDup = await _remoteService.findRemoteSchoolDuplicate(
        resolvedEn,
        resolvedAr,
      );
      if (remoteDup != null) {
        await _localDb.upsertSchool(remoteDup);
        throw DuplicateEducationEntryException(
          messageKey: 'education.duplicate_entry',
          existingEntry: remoteDup,
        );
      }
    } catch (e) {
      if (e is DuplicateEducationEntryException) rethrow;
      debugPrint(
        '[EDUCATION_REPO] Offline during remote dup check (school): $e',
      );
    }

    final school = EducationSchool(
      id: 'custom_school_${_uuid.v4()}',
      nameEn: resolvedEn,
      nameAr: resolvedAr,
      schoolDomain: resolvedDomain,
      category: category,
      systemType: gradeSystemId,
      governorate: governorate.trim(),
      isFixedTop: false,
      sortOrder: 900,
      gradeSystemId: gradeSystemId,
      status: EducationApprovalStatus.approved,
      isCustom: true,
      submittedBy: _remoteService.currentUserId,
      syncState: 'pending_upload',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    // Save locally immediately so the user can select it offline and right away.
    await _localDb.upsertSchool(school);

    final uploaded = await _submitWithSeedFallback(
      () => _remoteService.submitSchool(school),
    );
    if (uploaded) {
      await _localDb.markSynced('education_schools', school.id);
      return EducationSchool(
        id: school.id,
        nameEn: school.nameEn,
        nameAr: school.nameAr,
        schoolDomain: school.schoolDomain,
        category: school.category,
        systemType: school.systemType,
        governorate: school.governorate,
        isFixedTop: school.isFixedTop,
        sortOrder: school.sortOrder,
        gradeSystemId: school.gradeSystemId,
        status: school.status,
        isCustom: school.isCustom,
        submittedBy: school.submittedBy,
        syncState: 'synced',
        updatedAt: school.updatedAt,
      );
    }
    return school;
  }

  Future<EducationUniversity> addCustomUniversity({
    required String nameEn,
    required String nameAr,
    String type = 'custom',
    String governorate = '',
  }) async {
    final cleanEn = nameEn.trim();
    final cleanAr = nameAr.trim();
    final resolvedEn = cleanEn.isNotEmpty ? cleanEn : cleanAr;
    final resolvedAr = cleanAr.isNotEmpty ? cleanAr : cleanEn;

    final localDup = await _localDb.findDuplicateUniversity(
      resolvedEn,
      resolvedAr,
    );
    if (localDup != null) {
      throw DuplicateEducationEntryException(
        messageKey: 'education.duplicate_entry',
        existingEntry: localDup,
      );
    }

    try {
      final remoteDup = await _remoteService.findRemoteUniversityDuplicate(
        resolvedEn,
        resolvedAr,
      );
      if (remoteDup != null) {
        await _localDb.upsertUniversity(remoteDup);
        throw DuplicateEducationEntryException(
          messageKey: 'education.duplicate_entry',
          existingEntry: remoteDup,
        );
      }
    } catch (e) {
      if (e is DuplicateEducationEntryException) rethrow;
      debugPrint('[EDUCATION_REPO] Offline during remote dup check (univ): $e');
    }

    final university = EducationUniversity(
      id: 'custom_univ_${_uuid.v4()}',
      nameEn: resolvedEn,
      nameAr: resolvedAr,
      type: type,
      governorate: governorate.trim(),
      status: EducationApprovalStatus.approved,
      isCustom: true,
      submittedBy: _remoteService.currentUserId,
      syncState: 'pending_upload',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    await _localDb.upsertUniversity(university);

    final uploaded = await _submitWithSeedFallback(
      () => _remoteService.submitUniversity(university),
    );
    if (uploaded) {
      await _localDb.markSynced('education_universities', university.id);
      return EducationUniversity(
        id: university.id,
        nameEn: university.nameEn,
        nameAr: university.nameAr,
        type: university.type,
        governorate: university.governorate,
        status: university.status,
        isCustom: university.isCustom,
        submittedBy: university.submittedBy,
        syncState: 'synced',
        updatedAt: university.updatedAt,
      );
    }
    return university;
  }

  Future<EducationFaculty> addCustomFaculty({
    required String universityId,
    required String nameEn,
    required String nameAr,
    required String academicYearSystemId,
  }) async {
    final cleanEn = nameEn.trim();
    final cleanAr = nameAr.trim();
    final resolvedEn = cleanEn.isNotEmpty ? cleanEn : cleanAr;
    final resolvedAr = cleanAr.isNotEmpty ? cleanAr : cleanEn;

    final localDup = await _localDb.findDuplicateFaculty(
      universityId,
      resolvedEn,
      resolvedAr,
    );
    if (localDup != null) {
      throw DuplicateEducationEntryException(
        messageKey: 'education.duplicate_entry',
        existingEntry: localDup,
      );
    }

    try {
      final remoteDup = await _remoteService.findRemoteFacultyDuplicate(
        universityId,
        resolvedEn,
        resolvedAr,
      );
      if (remoteDup != null) {
        await _localDb.upsertFaculty(remoteDup);
        throw DuplicateEducationEntryException(
          messageKey: 'education.duplicate_entry',
          existingEntry: remoteDup,
        );
      }
    } catch (e) {
      if (e is DuplicateEducationEntryException) rethrow;
      debugPrint(
        '[EDUCATION_REPO] Offline during remote dup check (faculty): $e',
      );
    }

    final faculty = EducationFaculty(
      id: 'custom_fac_${_uuid.v4()}',
      universityId: universityId,
      nameEn: resolvedEn,
      nameAr: resolvedAr,
      facultyType: 'custom',
      academicYearSystemId: academicYearSystemId,
      status: EducationApprovalStatus.approved,
      isCustom: true,
      submittedBy: _remoteService.currentUserId,
      syncState: 'pending_upload',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    await _localDb.upsertFaculty(faculty);

    final uploaded = await _submitWithSeedFallback(
      () => _remoteService.submitFaculty(faculty),
    );
    if (uploaded) {
      await _localDb.markSynced('education_faculties', faculty.id);
      return EducationFaculty(
        id: faculty.id,
        universityId: faculty.universityId,
        nameEn: faculty.nameEn,
        nameAr: faculty.nameAr,
        facultyType: faculty.facultyType,
        academicYearSystemId: faculty.academicYearSystemId,
        status: faculty.status,
        isCustom: faculty.isCustom,
        submittedBy: faculty.submittedBy,
        syncState: 'synced',
        updatedAt: faculty.updatedAt,
      );
    }
    return faculty;
  }

  Future<EducationDepartment> addCustomDepartment({
    required String universityId,
    required String facultyId,
    required String nameEn,
    required String nameAr,
  }) async {
    final cleanEn = nameEn.trim();
    final cleanAr = nameAr.trim();
    final resolvedEn = cleanEn.isNotEmpty ? cleanEn : cleanAr;
    final resolvedAr = cleanAr.isNotEmpty ? cleanAr : cleanEn;

    final localDup = await _localDb.findDuplicateDepartment(
      facultyId,
      resolvedEn,
      resolvedAr,
    );
    if (localDup != null) {
      throw DuplicateEducationEntryException(
        messageKey: 'education.duplicate_entry',
        existingEntry: localDup,
      );
    }

    try {
      final remoteDup = await _remoteService.findRemoteDepartmentDuplicate(
        facultyId,
        resolvedEn,
        resolvedAr,
      );
      if (remoteDup != null) {
        await _localDb.upsertDepartment(remoteDup);
        throw DuplicateEducationEntryException(
          messageKey: 'education.duplicate_entry',
          existingEntry: remoteDup,
        );
      }
    } catch (e) {
      if (e is DuplicateEducationEntryException) rethrow;
      debugPrint('[EDUCATION_REPO] Offline during remote dup check (dept): $e');
    }

    final department = EducationDepartment(
      id: 'custom_dept_${_uuid.v4()}',
      facultyId: facultyId,
      universityId: universityId,
      nameEn: resolvedEn,
      nameAr: resolvedAr,
      status: EducationApprovalStatus.approved,
      isCustom: true,
      submittedBy: _remoteService.currentUserId,
      syncState: 'pending_upload',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    await _localDb.upsertDepartment(department);

    final uploaded = await _submitWithSeedFallback(
      () => _remoteService.submitDepartment(department),
    );
    if (uploaded) {
      await _localDb.markSynced('education_departments', department.id);
      return EducationDepartment(
        id: department.id,
        facultyId: department.facultyId,
        universityId: department.universityId,
        nameEn: department.nameEn,
        nameAr: department.nameAr,
        status: department.status,
        isCustom: department.isCustom,
        submittedBy: department.submittedBy,
        syncState: 'synced',
        updatedAt: department.updatedAt,
      );
    }
    return department;
  }

  /// Uploads a custom education entry immediately. If an in-flight seed upload
  /// hasn't finished yet (causing a foreign-key error), waits for seed upload
  /// to complete and retries once.
  Future<bool> _submitWithSeedFallback(Future<void> Function() action) async {
    try {
      if (_remoteSeedInFlight != null) {
        await _remoteSeedInFlight;
      }
      await action();
      return true;
    } catch (e) {
      debugPrint(
        '[EDUCATION_REPO] Initial custom upload attempt failed, ensuring remote seed & retrying: $e',
      );
      try {
        await ensureRemoteCatalogSeeded();
        await action();
        return true;
      } catch (retryError) {
        debugPrint(
          '[EDUCATION_REPO] Queued custom entry for later sync: $retryError',
        );
        return false;
      }
    }
  }

  Future<void> syncAllPendingAndCatalog() {
    return _syncInFlight ??= _runSyncAllPendingAndCatalog().whenComplete(
      () => _syncInFlight = null,
    );
  }

  Future<void> _runSyncAllPendingAndCatalog() async {
    try {
      await _localDb.ensureSeeded();
      await ensureRemoteCatalogSeeded();
      await _pushPendingCustomEntries();
      await _pullCatalogUpdates();
      _catalogSyncedThisSession = true;
    } catch (e) {
      debugPrint('[EDUCATION_REPO] Sync skipped/failed (offline?): $e');
    }
  }

  Future<void> _pushPendingCustomEntries() async {
    final pendingSchools = await _localDb.getPendingSyncSchools();
    for (final s in pendingSchools) {
      await _remoteService.submitSchool(s);
      await _localDb.markSynced('education_schools', s.id);
    }

    final pendingUnivs = await _localDb.getPendingSyncUniversities();
    for (final u in pendingUnivs) {
      await _remoteService.submitUniversity(u);
      await _localDb.markSynced('education_universities', u.id);
    }

    final pendingFaculties = await _localDb.getPendingSyncFaculties();
    for (final f in pendingFaculties) {
      await _remoteService.submitFaculty(f);
      await _localDb.markSynced('education_faculties', f.id);
    }

    final pendingDepartments = await _localDb.getPendingSyncDepartments();
    for (final d in pendingDepartments) {
      await _remoteService.submitDepartment(d);
      await _localDb.markSynced('education_departments', d.id);
    }
  }

  Future<void> _pullCatalogUpdates() async {
    final remoteSchools = await _remoteService.fetchApprovedSchools();
    if (remoteSchools.isNotEmpty) {
      await _localDb.upsertSchoolsBatch(remoteSchools);
    }

    final remoteUniversities = await _remoteService.fetchApprovedUniversities();
    if (remoteUniversities.isNotEmpty) {
      await _localDb.upsertUniversitiesBatch(remoteUniversities);
    }

    final remoteGradeSystems = await _remoteService.fetchGradeSystems();
    if (remoteGradeSystems.isNotEmpty) {
      await _localDb.upsertGradeSystemsBatch(remoteGradeSystems);
    }

    final remoteYearSystems = await _remoteService.fetchAcademicYearSystems();
    if (remoteYearSystems.isNotEmpty) {
      await _localDb.upsertAcademicYearSystemsBatch(remoteYearSystems);
    }

    final uid = _remoteService.currentUserId;
    if (uid != null && uid.isNotEmpty) {
      final userSchools = await _remoteService.fetchUserPendingSchools(uid);
      if (userSchools.isNotEmpty) {
        await _localDb.upsertSchoolsBatch(userSchools);
      }
      final userUnivs = await _remoteService.fetchUserPendingUniversities(uid);
      if (userUnivs.isNotEmpty) {
        await _localDb.upsertUniversitiesBatch(userUnivs);
      }
    }

    await _localDb.setMeta(
      'last_remote_sync_at',
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  Future<void> _syncRemoteFacultiesForUniversity(String universityId) async {
    try {
      final remote = await _remoteService.fetchApprovedFacultiesForUniversity(
        universityId,
      );
      if (remote.isNotEmpty) {
        await _localDb.upsertFacultiesBatch(remote);
      }
    } catch (e) {
      debugPrint('[EDUCATION_REPO] Faculty sync skipped ($universityId): $e');
    }
  }

  Future<void> _syncRemoteDepartmentsForFaculty(String facultyId) async {
    try {
      final remote = await _remoteService.fetchApprovedDepartmentsForFaculty(
        facultyId,
      );
      if (remote.isNotEmpty) {
        await _localDb.upsertDepartmentsBatch(remote);
      }
    } catch (e) {
      debugPrint('[EDUCATION_REPO] Department sync skipped ($facultyId): $e');
    }
  }
}
