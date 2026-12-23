import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';

class QuizMaterialPersistenceService {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final directory = await getApplicationDocumentsDirectory();
    final dbPath = p.join(directory.path, 'quizio.db');

    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE quiz_material_submissions (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            document_id TEXT NOT NULL,
            file_name TEXT NOT NULL,
            original_file_path TEXT NOT NULL,
            local_file_path TEXT NOT NULL,
            supabase_file_path TEXT,
            file_size_bytes INTEGER NOT NULL,
            file_type TEXT NOT NULL,
            quiz_config TEXT NOT NULL,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<String> copyMaterialLocally(UploadedDocumentModel document) async {
    final appDirectory = await getApplicationDocumentsDirectory();
    final materialsDirectory = Directory(p.join(appDirectory.path, 'quiz_materials'));
    if (!await materialsDirectory.exists()) {
      await materialsDirectory.create(recursive: true);
    }

    final safeName = '${document.id}_${document.fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
    final destination = p.join(materialsDirectory.path, safeName);

    if (document.rawBytes != null) {
      await File(destination).writeAsBytes(document.rawBytes!, flush: true);
    } else if (document.filePath.isNotEmpty) {
      await File(document.filePath).copy(destination);
    }

    return destination;
  }

  Future<void> saveSubmission({
    required UploadedDocumentModel document,
    required QuizConfigModel config,
    required String localFilePath,
    required String? supabaseFilePath,
  }) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    await db.insert(
      'quiz_material_submissions',
      {
        'id': document.id,
        'user_id': uid,
        'document_id': document.id,
        'file_name': document.fileName,
        'original_file_path': document.filePath,
        'local_file_path': localFilePath,
        'supabase_file_path': supabaseFilePath,
        'file_size_bytes': document.sizeBytes,
        'file_type': document.fileType.extension,
        'quiz_config': jsonEncode(config.toMap()),
        'status': supabaseFilePath == null ? 'local_only' : 'saved',
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
