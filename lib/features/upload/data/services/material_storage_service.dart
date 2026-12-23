import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/uploaded_document_model.dart';

class MaterialStorageService {
  static const String bucket = 'materials';


  Future<String> uploadMaterial({
    required UploadedDocumentModel document,
    required String localFilePath,
  }) async {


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

  Future<void> deleteMaterial(String storagePath) async {
    final trimmed = storagePath.trim();
    if (trimmed.isEmpty) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw const MaterialStorageException(
        'Please sign in before deleting a material file.',
      );
    }

    await Supabase.instance.client.storage.from(bucket).remove([trimmed]);
  }
}

class MaterialStorageException implements Exception {
  final String message;

  const MaterialStorageException(this.message);

  @override
  String toString() => message;
}

