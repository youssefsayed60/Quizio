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
      throw const MaterialStorageException(
        'Please sign in before uploading a material file.',
      );
    }

    final bytes = document.rawBytes ?? await File(localFilePath).readAsBytes();
    final safeFileName = document.fileName.replaceAll(
      RegExp(r'[^A-Za-z0-9._-]'),
      '_',
    );
    final storagePath = '$uid/${document.id}/$safeFileName';

    await Supabase.instance.client.storage
        .from(bucket)
        .uploadBinary(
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

  Future<void> deleteUserFiles(String userId) async {
    final uid = userId.trim();
    if (uid.isEmpty) return;

    final storage = Supabase.instance.client.storage.from(bucket);
    final paths = await _listUserFilePaths(storage, uid);
    if (paths.isEmpty) return;

    const chunkSize = 100;
    for (var i = 0; i < paths.length; i += chunkSize) {
      final end = i + chunkSize > paths.length ? paths.length : i + chunkSize;
      await storage.remove(paths.sublist(i, end));
    }
  }

  Future<List<String>> _listUserFilePaths(
    StorageFileApi storage,
    String userId,
  ) async {
    final paths = <String>[];
    String? cursor;

    do {
      final result = await storage.listPaginated(
        options: PaginatedSearchOptions(
          prefix: '$userId/',
          cursor: cursor,
          limit: 1000,
        ),
      );

      for (final file in result.objects) {
        paths.add(file.key ?? '$userId/${file.name}');
      }

      cursor = result.hasNext ? result.nextCursor : null;
    } while (cursor != null && cursor.isNotEmpty);

    return paths.toSet().toList();
  }
}

class MaterialStorageException implements Exception {
  final String message;

  const MaterialStorageException(this.message);

  @override
  String toString() => message;
}
