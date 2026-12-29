import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../models/education_models.dart';

class EducationRemoteService {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  EducationRemoteService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _injectedFirestore = firestore,
      _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  String? get currentUserId {
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  static const String schoolsCollection = 'education_schools';
  static const String universitiesCollection = 'education_universities';
  static const String facultiesCollection = 'education_faculties';
  static const String departmentsCollection = 'education_departments';
  static const String gradeSystemsCollection = 'education_grade_systems';
  static const String yearSystemsCollection = 'education_academic_year_systems';
  static const String submissionsCollection = 'education_submissions';
  static const String metaCollection = 'education_meta';

  Future<Map<String, dynamic>?> fetchCatalogMeta() async {
    final doc = await _firestore
        .collection(metaCollection)
        .doc('catalog')
        .get();
    return doc.data();
  }

  Future<List<EducationGradeSystem>> fetchGradeSystems() async {
    final snap = await _firestore.collection(gradeSystemsCollection).get();
    return snap.docs
        .map((d) => EducationGradeSystem.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchAcademicYearSystems() async {
    final snap = await _firestore.collection(yearSystemsCollection).get();
    return snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
  }

  Future<List<EducationSchool>> fetchApprovedSchools() async {
    final snap = await _firestore
        .collection(schoolsCollection)
        .where('status', isEqualTo: 'approved')
        .get();
    return snap.docs
        .map((d) => EducationSchool.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<List<EducationUniversity>> fetchApprovedUniversities() async {
    final snap = await _firestore
        .collection(universitiesCollection)
        .where('status', isEqualTo: 'approved')
        .get();
    return snap.docs
        .map((d) => EducationUniversity.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<List<EducationFaculty>> fetchApprovedFacultiesForUniversity(
    String universityId,
  ) async {
    final snap = await _firestore
        .collection(facultiesCollection)
        .where('universityId', isEqualTo: universityId)
        .where('status', isEqualTo: 'approved')
        .get();
    return snap.docs
        .map((d) => EducationFaculty.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<List<EducationDepartment>> fetchApprovedDepartmentsForFaculty(
    String facultyId,
  ) async {
    final snap = await _firestore
        .collection(departmentsCollection)
        .where('facultyId', isEqualTo: facultyId)
        .where('status', isEqualTo: 'approved')
        .get();
    return snap.docs
        .map((d) => EducationDepartment.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  /// Checks if an entry with matching English or Arabic normalized name already exists publicly.
  Future<EducationSchool?> findRemoteSchoolDuplicate(
    String nameEn,
    String nameAr,
  ) async {
    final normEn = EducationNormalizer.normalizeEn(nameEn);
    final normAr = EducationNormalizer.normalizeAr(nameAr);

    if (normEn.isNotEmpty) {
      final snap = await _firestore
          .collection(schoolsCollection)
          .where('normalizedEn', isEqualTo: normEn)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationSchool.fromMap({...d.data(), 'id': d.id});
      }
    }
    if (normAr.isNotEmpty) {
      final snap = await _firestore
          .collection(schoolsCollection)
          .where('normalizedAr', isEqualTo: normAr)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationSchool.fromMap({...d.data(), 'id': d.id});
      }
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
      final snap = await _firestore
          .collection(universitiesCollection)
          .where('normalizedEn', isEqualTo: normEn)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationUniversity.fromMap({...d.data(), 'id': d.id});
      }
    }
    if (normAr.isNotEmpty) {
      final snap = await _firestore
          .collection(universitiesCollection)
          .where('normalizedAr', isEqualTo: normAr)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationUniversity.fromMap({...d.data(), 'id': d.id});
      }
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
      final snap = await _firestore
          .collection(facultiesCollection)
          .where('universityId', isEqualTo: universityId)
          .where('normalizedEn', isEqualTo: normEn)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationFaculty.fromMap({...d.data(), 'id': d.id});
      }
    }
    if (normAr.isNotEmpty) {
      final snap = await _firestore
          .collection(facultiesCollection)
          .where('universityId', isEqualTo: universityId)
          .where('normalizedAr', isEqualTo: normAr)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationFaculty.fromMap({...d.data(), 'id': d.id});
      }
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
      final snap = await _firestore
          .collection(departmentsCollection)
          .where('facultyId', isEqualTo: facultyId)
          .where('normalizedEn', isEqualTo: normEn)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationDepartment.fromMap({...d.data(), 'id': d.id});
      }
    }
    if (normAr.isNotEmpty) {
      final snap = await _firestore
          .collection(departmentsCollection)
          .where('facultyId', isEqualTo: facultyId)
          .where('normalizedAr', isEqualTo: normAr)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        return EducationDepartment.fromMap({...d.data(), 'id': d.id});
      }
    }
    return null;
  }

  Future<void> submitSchool(EducationSchool school) async {
    await _firestore
        .collection(schoolsCollection)
        .doc(school.id)
        .set(school.toFirestoreMap(), SetOptions(merge: true));
    await _recordSubmission(
      entityType: 'school',
      entityId: school.id,
      payload: school.toFirestoreMap(),
    );
    debugPrint('[EDUCATION_REMOTE] Submitted custom school: ${school.id}');
  }

  Future<void> submitUniversity(EducationUniversity university) async {
    await _firestore
        .collection(universitiesCollection)
        .doc(university.id)
        .set(university.toFirestoreMap(), SetOptions(merge: true));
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
    await _firestore
        .collection(facultiesCollection)
        .doc(faculty.id)
        .set(faculty.toFirestoreMap(), SetOptions(merge: true));
    await _recordSubmission(
      entityType: 'faculty',
      entityId: faculty.id,
      payload: faculty.toFirestoreMap(),
    );
    debugPrint('[EDUCATION_REMOTE] Submitted custom faculty: ${faculty.id}');
  }

  Future<void> submitDepartment(EducationDepartment department) async {
    await _firestore
        .collection(departmentsCollection)
        .doc(department.id)
        .set(department.toFirestoreMap(), SetOptions(merge: true));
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
    await _firestore.collection(submissionsCollection).doc(entityId).set({
      'entityType': entityType,
      'entityId': entityId,
      'status': 'pending',
      'submittedBy': currentUserId,
      'submittedAt': FieldValue.serverTimestamp(),
      'payload': payload,
    }, SetOptions(merge: true));
  }

  /// Fetches any entries submitted by the current user or approved entries updated remotely.
  Future<List<EducationSchool>> fetchUserPendingSchools(String uid) async {
    if (uid.isEmpty) return const [];
    final snap = await _firestore
        .collection(schoolsCollection)
        .where('submittedBy', isEqualTo: uid)
        .get();
    return snap.docs
        .map((d) => EducationSchool.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<List<EducationUniversity>> fetchUserPendingUniversities(
    String uid,
  ) async {
    if (uid.isEmpty) return const [];
    final snap = await _firestore
        .collection(universitiesCollection)
        .where('submittedBy', isEqualTo: uid)
        .get();
    return snap.docs
        .map((d) => EducationUniversity.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }
}
