import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../features/auth/data/models/education_models.dart';
import 'local_notification_service.dart';

class FCMServices {
  static const String _serviceAccountPath =
      'assets/quizio-15d8c-firebase-adminsdk-fbsvc-68f2d72b33.json';
  static const String _serviceAccountPrefsKey = 'service_account_json';
  static const String _subscribedTopicPrefsKey = 'fcm_subscribed_topic';

  static bool _messagingInitialized = false;
  static StreamSubscription<RemoteMessage>? _onMessageSub;

  static bool get _supportsTopicSubscription =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> initializeServiceAccount() async {
    try {
      final jsonString = await rootBundle.loadString(_serviceAccountPath);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_serviceAccountPrefsKey, jsonString);
      debugPrint("[FCM] Service account JSON saved to SharedPreferences");
    } catch (e) {
      debugPrint("[FCM] Error initializing service account: $e");
    }
  }

  static Future<void> initializeMessaging() async {
    if (_messagingInitialized || !_supportsTopicSubscription) return;
    _messagingInitialized = true;

    try {
      await FirebaseMessaging.instance.requestPermission();
      await LocalNotificationService().initialize();
      await _onMessageSub?.cancel();
      _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
        final senderUid = message.data['senderUid']?.toString();
        final currentUid = FirebaseAuth.instance.currentUser?.uid;
        if (senderUid != null &&
            senderUid.isNotEmpty &&
            currentUid != null &&
            senderUid == currentUid) {
          return;
        }

        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'Notification';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';

        LocalNotificationService().showBasicNotification(
          id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 30),
          title: title,
          body: body,
          payload: message.data['quizId']?.toString(),
        );
      });
      debugPrint('[FCM] Messaging initialized');
    } catch (e) {
      _messagingInitialized = false;
      debugPrint('[FCM] Error initializing messaging: $e');
    }
  }

  static String? _clean(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Sanitizes a topic segment so it contains only FCM-allowed characters
  /// (`[a-zA-Z0-9_.~]`), keeping `-` exclusively as the segment separator.
  static String _sanitizeSegment(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) return '';

    var cleaned = trimmed
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll('-', '_')
        .replaceAll(RegExp(r'[^a-z0-9_.~]'), '')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    if (cleaned.isEmpty) {
      final hex = utf8
          .encode(trimmed)
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      cleaned = 'u_$hex';
    }
    return cleaned;
  }

  static String? _formatTopic(List<String?> rawSegments) {
    final sanitized = <String>[];
    for (final raw in rawSegments) {
      if (raw == null) return null;
      final seg = _sanitizeSegment(raw);
      if (seg.isEmpty) return null;
      sanitized.add(seg);
    }
    final joined = sanitized.join('-');
    if (joined.isEmpty) return null;
    return joined.length <= 200 ? joined : joined.substring(0, 200);
  }

  /// Builds the FCM topic name from a Firestore user map:
  /// - School: `<schoolDomain>-<gradeLevel>` (falls back to schoolId/schoolName
  ///   when `schoolDomain` is not set).
  /// - University: `<university>-<college>-<major>-<academicYear>`.
  static String? buildCommunityTopicFromUserMap(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) return null;

    final educationStatus = _clean(data['educationStatus']) ?? '';
    final educationalLevel =
        (_clean(data['educationalLevel']) ?? '').toLowerCase();

    final schoolId = _clean(data['schoolId']);
    final schoolDomain =
        _clean(data['schoolDomain']) ?? _clean(data['school_domain']);
    final schoolNameEn = _clean(data['schoolNameEn']);
    final schoolNameAr = _clean(data['schoolNameAr']);
    final schoolNamePlain = _clean(data['schoolName']);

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

    if (isSchoolUser) {
      final legacySchool = _clean(data['universityName']);
      final validLegacySchool = (legacySchool != null &&
              legacySchool != 'Google Account' &&
              legacySchool != 'Apple Account' &&
              legacySchool != 'Not specified')
          ? legacySchool
          : null;

      final resolvedDomain = schoolDomain ??
          schoolId ??
          schoolNameEn ??
          schoolNamePlain ??
          schoolNameAr ??
          validLegacySchool;
      final resolvedGrade = _clean(data['schoolGradeNameEn']) ??
          _clean(data['academicYear']) ??
          _clean(data['schoolGradeId']) ??
          _clean(data['schoolGradeNameAr']);

      return _formatTopic([resolvedDomain, resolvedGrade]);
    }

    var university = _clean(data['universityNameEn']) ??
        _clean(data['universityName']) ??
        _clean(data['universityId']) ??
        _clean(data['universityNameAr']);
    if (university == 'Google Account' ||
        university == 'Apple Account' ||
        university == 'Not specified') {
      university = null;
    }

    var college = _clean(data['facultyNameEn']) ??
        _clean(data['facultyName']) ??
        _clean(data['facultyId']) ??
        _clean(data['facultyNameAr']);
    var major = _clean(data['departmentNameEn']) ??
        _clean(data['departmentName']) ??
        _clean(data['departmentId']) ??
        _clean(data['departmentNameAr']);

    if ((college == null || major == null) && data['academicField'] is String) {
      final parts = (data['academicField'] as String)
          .split('•')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        college ??= parts[0];
        major ??= parts[1];
      }
    }

    final academicYear = _clean(data['academicYearNameEn']) ??
        _clean(data['academicYear']) ??
        _clean(data['academicYearId']) ??
        (data['graduationYear'] != null
            ? 'class_of_${data['graduationYear']}'
            : null) ??
        _clean(data['academicYearNameAr']);

    return _formatTopic([university, college, major, academicYear]);
  }

  /// Subscribes the current device to the user's community FCM topic and
  /// unsubscribes from any previously subscribed topic if it changed.
  static Future<String?> subscribeToUserTopic(
    Map<String, dynamic>? userData, {
    bool force = false,
  }) async {
    final topic = buildCommunityTopicFromUserMap(userData);
    if (topic == null || topic.isEmpty) return null;
    if (!_supportsTopicSubscription) return topic;

    try {
      await initializeMessaging();
      final prefs = await SharedPreferences.getInstance();
      final prevTopic = prefs.getString(_subscribedTopicPrefsKey);

      if (prevTopic != null && prevTopic.isNotEmpty && prevTopic != topic) {
        try {
          await FirebaseMessaging.instance.unsubscribeFromTopic(prevTopic);
          debugPrint('[FCM] Unsubscribed from old topic: $prevTopic');
        } catch (e) {
          debugPrint('[FCM] Unsubscribe warning ($prevTopic): $e');
        }
      }

      if (force || prevTopic != topic) {
        await FirebaseMessaging.instance.subscribeToTopic(topic);
        await prefs.setString(_subscribedTopicPrefsKey, topic);
        debugPrint('[FCM] Subscribed to topic: $topic');
      }
    } catch (e) {
      debugPrint('[FCM] Error subscribing to topic ($topic): $e');
    }
    return topic;
  }

  /// Fetches the signed-in user's Firestore document and ensures their device
  /// is subscribed to their current community topic.
  static Future<void> syncTopicForCurrentUser() async {
    if (!_supportsTopicSubscription) return;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || uid.isEmpty) return;
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        await subscribeToUserTopic(doc.data()!);
      }
    } catch (e) {
      debugPrint('[FCM] syncTopicForCurrentUser warning: $e');
    }
  }

  /// Unsubscribes from the saved community topic (e.g. on sign-out).
  static Future<void> unsubscribeFromSavedTopic() async {
    if (!_supportsTopicSubscription) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final prevTopic = prefs.getString(_subscribedTopicPrefsKey);
      if (prevTopic != null && prevTopic.isNotEmpty) {
        await FirebaseMessaging.instance.unsubscribeFromTopic(prevTopic);
        debugPrint('[FCM] Unsubscribed from topic on sign-out: $prevTopic');
      }
      await prefs.remove(_subscribedTopicPrefsKey);
    } catch (e) {
      debugPrint('[FCM] unsubscribeFromSavedTopic warning: $e');
    }
  }

  static Future<void> sendTopicNotification({
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      String? jsonString;

      try {
        jsonString = await rootBundle.loadString(_serviceAccountPath);
      } catch (e) {
        debugPrint("[FCM] rootBundle failed, trying SharedPreferences: $e");
        final prefs = await SharedPreferences.getInstance();
        jsonString = prefs.getString(_serviceAccountPrefsKey);

        if (jsonString == null) {
          debugPrint("[FCM] Service account not found in SharedPreferences");
          return;
        }
      }

      await _sendNotificationWithJson(
        jsonString: jsonString,
        topic: topic,
        title: title,
        body: body,
        data: data,
      );
    } catch (e) {
      debugPrint("SendTopicNotification Error: $e");
    }
  }

  static Future<void> sendTopicNotificationFromJson({
    required String jsonString,
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      await _sendNotificationWithJson(
        jsonString: jsonString,
        topic: topic,
        title: title,
        body: body,
        data: data,
      );
    } catch (e) {
      debugPrint("SendTopicNotificationFromJson Error: $e");
    }
  }

  static Future<void> _sendNotificationWithJson({
    required String jsonString,
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      final Map serviceAccount = jsonDecode(jsonString);
      final String projectId = serviceAccount["project_id"];

      final credentials = ServiceAccountCredentials.fromJson(serviceAccount);
      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final client = await clientViaServiceAccount(credentials, scopes);
      try {
        final String accessToken = client.credentials.accessToken.data;

        final url = Uri.parse(
          'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
        );

        final response = await http.post(
          url,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            "message": {
              "topic": topic,
              "notification": {"title": title, "body": body},
              if (data != null && data.isNotEmpty) "data": data,
              "android": {"priority": "high"},
              "apns": {
                "headers": {"apns-priority": "10"},
              },
            },
          }),
        );

        debugPrint("FCM Response (${response.statusCode}): ${response.body}");

        if (response.statusCode != 200) {
          debugPrint("[FCM] Failed to send notification: ${response.body}");
        }
      } finally {
        client.close();
      }
    } catch (e) {
      debugPrint("_sendNotificationWithJson Error: $e");
      rethrow;
    }
  }
}
