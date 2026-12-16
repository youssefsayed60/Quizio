import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/uploaded_document_model.dart';

class MaterialStorageService {
  static const String bucket = String.fromEnvironment(
    'SUPABASE_BUCKET',
    defaultValue: 'materials',
  );

  bool get isConfigured =>
      const String.fromEnvironment('SUPABASE_URL').isNotEmpty &&
      const String.fromEnvironment('SUPABASE_ANON_KEY').isNotEmpty;

  Future<String> uploadMaterial({
    required UploadedDocumentModel document,
    required String localFilePath,
  }) async {
    if (!isConfigured) {
      throw const MaterialStorageException(
        'Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw const MaterialStorageException('Please sign in before uploading a material file.');
    }

    final bytes = document.rawBytes ?? await File(localFilePath).readAsBytes();
    final safeFileName = document.fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final storagePath = '$uid/${document.id}/$safeFileName';

    await Supabase.instance.client.storage.from(bucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: document.mimeType,
            upsert: true,
          ),
        );

    return storagePath;
  }
}

class MaterialStorageException implements Exception {
  final String message;

  const MaterialStorageException(this.message);

  @override
  String toString() => message;
}

