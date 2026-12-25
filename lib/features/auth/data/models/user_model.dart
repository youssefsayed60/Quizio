import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String username;
  final String email;
  final String universityName;
  final String educationalLevel;
  final String academicField;
  final String academicYear;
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
    this.xp = 600, // 100 email + 500 welcome bonus
    this.streak = 1,
    this.photoUrl = '',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final academicTrack = academicField.isNotEmpty && academicYear.isNotEmpty
        ? '$academicField • $academicYear'
        : educationalLevel;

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
      'xp': xp,
      'streak': streak,
      'photoUrl': photoUrl,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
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
      xp: map['xp'] ?? 600,
      streak: map['streak'] ?? 1,
      photoUrl: map['photoUrl'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
