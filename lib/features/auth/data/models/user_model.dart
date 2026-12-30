import '../../../../core/supabase/supabase_db.dart';
import 'education_models.dart';

class UserModel {
  final String uid;
  final String name;
  final String username;
  final String email;
  final String universityName;
  final String educationalLevel;
  final String academicField;
  final String academicYear;

  // Structured Education Fields
  final String educationStatus; // 'school_student' | 'university_student' | 'graduated'
  final String? schoolId;
  final String? schoolNameEn;
  final String? schoolNameAr;
  final String? schoolDomain;
  final String? schoolGradeId;
  final String? schoolGradeNameEn;
  final String? schoolGradeNameAr;
  final String? universityId;
  final String? universityNameEn;
  final String? universityNameAr;
  final String? facultyId;
  final String? facultyNameEn;
  final String? facultyNameAr;
  final String? departmentId;
  final String? departmentNameEn;
  final String? departmentNameAr;
  final String? academicYearId;
  final String? academicYearNameEn;
  final String? academicYearNameAr;
  final int? graduationYear;

  final int xp;
  final int streak;
  final String photoUrl;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.username,
    required this.email,
    required this.universityName,
    required this.educationalLevel,
    this.academicField = '',
    this.academicYear = '',
    this.educationStatus = '',
    this.schoolId,
    this.schoolNameEn,
    this.schoolNameAr,
    this.schoolDomain,
    this.schoolGradeId,
    this.schoolGradeNameEn,
    this.schoolGradeNameAr,
    this.universityId,
    this.universityNameEn,
    this.universityNameAr,
    this.facultyId,
    this.facultyNameEn,
    this.facultyNameAr,
    this.departmentId,
    this.departmentNameEn,
    this.departmentNameAr,
    this.academicYearId,
    this.academicYearNameEn,
    this.academicYearNameAr,
    this.graduationYear,
    this.xp = 600, // 100 email + 500 welcome bonus
    this.streak = 1,
    this.photoUrl = '',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final academicTrack = _resolveAcademicTrack();

    return {
      'uid': uid,
      'name': name,
      'username': username,
      'email': email,
      'universityName': universityName,
      'educationalLevel': educationalLevel,
      'academicField': academicField,
      'academicYear': academicYear,
      'academicTrack': academicTrack,
      if (educationStatus.isNotEmpty) 'educationStatus': educationStatus,
      if (schoolId != null) 'schoolId': schoolId,
      if (schoolNameEn != null) 'schoolNameEn': schoolNameEn,
      if (schoolNameAr != null) 'schoolNameAr': schoolNameAr,
      if (schoolDomain != null && schoolDomain!.trim().isNotEmpty)
        'schoolDomain': schoolDomain!.trim(),
      if (schoolGradeId != null) 'schoolGradeId': schoolGradeId,
      if (schoolGradeNameEn != null) 'schoolGradeNameEn': schoolGradeNameEn,
      if (schoolGradeNameAr != null) 'schoolGradeNameAr': schoolGradeNameAr,
      if (universityId != null) 'universityId': universityId,
      if (universityNameEn != null) 'universityNameEn': universityNameEn,
      if (universityNameAr != null) 'universityNameAr': universityNameAr,
      if (facultyId != null) 'facultyId': facultyId,
      if (facultyNameEn != null) 'facultyNameEn': facultyNameEn,
      if (facultyNameAr != null) 'facultyNameAr': facultyNameAr,
      if (departmentId != null) 'departmentId': departmentId,
      if (departmentNameEn != null) 'departmentNameEn': departmentNameEn,
      if (departmentNameAr != null) 'departmentNameAr': departmentNameAr,
      if (academicYearId != null) 'academicYearId': academicYearId,
      if (academicYearNameEn != null) 'academicYearNameEn': academicYearNameEn,
      if (academicYearNameAr != null) 'academicYearNameAr': academicYearNameAr,
      if (graduationYear != null) 'graduationYear': graduationYear,
      'xp': xp,
      'streak': streak,
      'photoUrl': photoUrl,
      'createdAt': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
    };
  }

  String _resolveAcademicTrack() {
    if (educationStatus == EducationStatus.schoolStudent.code) {
      final parts = [
        schoolNameEn ?? universityName,
        schoolGradeNameEn ?? academicYear,
      ].where((e) => e.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' • ');
    }
    if (educationStatus == EducationStatus.universityStudent.code) {
      final parts = [
        universityNameEn ?? universityName,
        facultyNameEn,
        departmentNameEn,
        academicYearNameEn ?? academicYear,
      ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' • ');
    }
    if (educationStatus == EducationStatus.graduated.code) {
      final parts = [
        universityNameEn ?? universityName,
        facultyNameEn,
        departmentNameEn,
        if (graduationYear != null) 'Class of $graduationYear',
      ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' • ');
    }
    if (academicField.isNotEmpty && academicYear.isNotEmpty) {
      return '$academicField • $academicYear';
    }
    if (universityName.isNotEmpty && academicYear.isNotEmpty) {
      return '$universityName • $academicYear';
    }
    return educationalLevel;
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      universityName: map['universityName'] ?? '',
      educationalLevel: map['educationalLevel'] ?? 'University / College',
      academicField: map['academicField'] ?? '',
      academicYear: map['academicYear'] ?? '',
      educationStatus: map['educationStatus'] ?? '',
      schoolId: map['schoolId'] as String?,
      schoolNameEn: map['schoolNameEn'] as String?,
      schoolNameAr: map['schoolNameAr'] as String?,
      schoolDomain: map['schoolDomain'] as String?,
      schoolGradeId: map['schoolGradeId'] as String?,
      schoolGradeNameEn: map['schoolGradeNameEn'] as String?,
      schoolGradeNameAr: map['schoolGradeNameAr'] as String?,
      universityId: map['universityId'] as String?,
      universityNameEn: map['universityNameEn'] as String?,
      universityNameAr: map['universityNameAr'] as String?,
      facultyId: map['facultyId'] as String?,
      facultyNameEn: map['facultyNameEn'] as String?,
      facultyNameAr: map['facultyNameAr'] as String?,
      departmentId: map['departmentId'] as String?,
      departmentNameEn: map['departmentNameEn'] as String?,
      departmentNameAr: map['departmentNameAr'] as String?,
      academicYearId: map['academicYearId'] as String?,
      academicYearNameEn: map['academicYearNameEn'] as String?,
      academicYearNameAr: map['academicYearNameAr'] as String?,
      graduationYear: (map['graduationYear'] as num?)?.toInt(),
      xp: (map['xp'] as num?)?.toInt() ?? 600,
      streak: (map['streak'] as num?)?.toInt() ?? 1,
      photoUrl: map['photoUrl'] ?? '',
      createdAt: SupabaseDb.parseDateTime(map['createdAt']),
    );
  }
}
