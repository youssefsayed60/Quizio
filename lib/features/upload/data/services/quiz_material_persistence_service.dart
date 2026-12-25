import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../../../library/data/models/library_material_model.dart';

class ExistingMaterialSubmission {
  final String id;
  final String documentId;
  final String localFilePath;
  final String supabaseFilePath;

  const ExistingMaterialSubmission({
    required this.id,
    required this.documentId,
    required this.localFilePath,
    required this.supabaseFilePath,
  });
}

class QuizMaterialPersistenceService {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final directory = await getApplicationDocumentsDirectory();
    final dbPath = p.join(directory.path, 'quizio.db');
    debugPrint('[MATERIAL_LOCAL_DB] Opening SQLite db at: $dbPath');

    _database = await openDatabase(
      dbPath,
      version: 3,
      onCreate: (db, version) async {
        debugPrint('[MATERIAL_LOCAL_DB] Creating quiz_material_submissions table (v$version)');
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
            created_at TEXT NOT NULL,
            updated_at TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await _ensureUpdatedAtColumn(db);
        }
      },
    );

    return _database!;
  }

  Future<void> _ensureUpdatedAtColumn(Database db) async {
    final columns = await db.rawQuery(
      'PRAGMA table_info(quiz_material_submissions)',
    );
    final hasUpdatedAt = columns.any(
      (col) => col['name']?.toString() == 'updated_at',
    );
    if (!hasUpdatedAt) {
      await db.execute('''
        ALTER TABLE quiz_material_submissions ADD COLUMN updated_at TEXT
      ''');
    }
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

  Future<ExistingMaterialSubmission?> findExistingSubmission(
    UploadedDocumentModel document,
  ) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final maps = await db.query(
      'quiz_material_submissions',
      columns: ['id', 'document_id', 'local_file_path', 'supabase_file_path'],
      where: 'user_id = ? AND file_name = ? AND file_size_bytes = ? '
          'AND file_type = ? AND supabase_file_path IS NOT NULL '
          'AND supabase_file_path != ?',
      whereArgs: [
        uid,
        document.fileName,
        document.sizeBytes,
        document.fileType.extension,
        '',
      ],
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    final row = maps.first;
    final supabasePath = (row['supabase_file_path'] as String? ?? '').trim();
    if (supabasePath.isEmpty) return null;

    return ExistingMaterialSubmission(
      id: row['id'] as String,
      documentId: row['document_id'] as String,
      localFilePath: row['local_file_path'] as String,
      supabaseFilePath: supabasePath,
    );
  }

  Future<void> saveSubmission({
    required UploadedDocumentModel document,
    required QuizConfigModel config,
    required String localFilePath,
    required String? supabaseFilePath,
  }) async {
    final existing = await findExistingSubmission(document);
    if (existing != null && existing.id != document.id) {
      return;
    }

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
    debugPrint(
      '[MATERIAL_LOCAL_DB] SAVED submission: id=${document.id}, fileName="${document.fileName}", '
      'localPath=$localFilePath, status=${supabaseFilePath == null ? 'local_only' : 'saved'}, uid=$uid',
    );
  }

  Future<List<LibraryMaterialModel>> getAllMaterials() async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final List<Map<String, dynamic>> maps = await db.query(
      'quiz_material_submissions',
      where: 'user_id = ?',
      whereArgs: [uid],
      orderBy: 'created_at DESC',
    );

    debugPrint('[MATERIAL_LOCAL_DB] READ getAllMaterials: count=${maps.length}, uid=$uid');

    final materials = <LibraryMaterialModel>[];
    for (final rawMap in maps) {
      var model = _mapToLibraryMaterialModel(rawMap);
      // Always repair file size if it's 0 or missing
      if (model.fileSizeBytes <= 0 && model.localFilePath.trim().isNotEmpty) {
        try {
          final file = File(model.localFilePath);
          if (await file.exists()) {
            final actualBytes = await file.length();
            if (actualBytes > 0) {
              await db.update(
                'quiz_material_submissions',
                {
                  'file_size_bytes': actualBytes,
                  'updated_at': DateTime.now().toIso8601String(),
                },
                where: 'id = ?',
                whereArgs: [model.id],
              );
              model = model.copyWith(fileSizeBytes: actualBytes);
              debugPrint(
                '[MATERIAL_LOCAL_DB] REPAIRED file_size_bytes for id=${model.id}: 0 -> $actualBytes bytes',
              );
            }
          }
        } catch (e) {
          debugPrint('[MATERIAL_LOCAL_DB] Size repair skipped for id=${model.id}: $e');
        }
      }
      materials.add(model);
    }
    return materials;
  }

  Future<LibraryMaterialModel?> getMaterialById(String id) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final List<Map<String, dynamic>> maps = await db.query(
      'quiz_material_submissions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, uid],
    );

    if (maps.isEmpty) return null;
    return _mapToLibraryMaterialModel(maps.first);
  }

  LibraryMaterialModel _mapToLibraryMaterialModel(Map<String, dynamic> map) {
    return LibraryMaterialModel(
      id: map['id'] as String,
      fileName: map['file_name'] as String,
      localFilePath: map['local_file_path'] as String,
      fileSizeBytes: map['file_size_bytes'] as int,
      fileType: map['file_type'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : null,
      status: map['status'] as String,
      supabaseFilePath: map['supabase_file_path'] as String?,
    );
  }

  Future<void> deleteMaterial(String id) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final material = await getMaterialById(id);
    if (material != null && material.localFilePath.trim().isNotEmpty) {
      final file = File(material.localFilePath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await db.delete(
      'quiz_material_submissions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, uid],
    );
    debugPrint('[MATERIAL_LOCAL_DB] DELETED material: id=$id, uid=$uid');
  }

  Future<void> renameMaterial(String id, String newFileName) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final material = await getMaterialById(id);
    if (material == null) return;

    final trimmed = newFileName.trim();
    if (trimmed.isEmpty) return;

    final ext = material.fileType.trim().isNotEmpty
        ? '.${material.fileType.trim()}'
        : '';
    final resolvedFileName =
        (p.extension(trimmed).isEmpty && ext.isNotEmpty)
            ? '$trimmed$ext'
            : trimmed;

    var updatedLocalPath = material.localFilePath;
    if (material.localFilePath.trim().isNotEmpty) {
      final file = File(material.localFilePath);
      if (await file.exists()) {
        final directory = p.dirname(material.localFilePath);
        final safeName =
            '${id}_${resolvedFileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
        final newPath = p.join(directory, safeName);
        if (newPath != material.localFilePath) {
          await file.rename(newPath);
        }
        updatedLocalPath = newPath;
      }
    }

    await db.update(
      'quiz_material_submissions',
      {
        'file_name': resolvedFileName,
        'local_file_path': updatedLocalPath,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, uid],
    );
  }

  Future<void> replaceMaterial(
    String id,
    UploadedDocumentModel newDocument,
  ) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final oldMaterial = await getMaterialById(id);
    if (oldMaterial != null) {
      final oldFile = File(oldMaterial.localFilePath);
      if (await oldFile.exists()) {
        await oldFile.delete();
      }
    }

    final newLocalPath = await copyMaterialLocally(newDocument);

    await db.update(
      'quiz_material_submissions',
      {
        'file_name': newDocument.fileName,
        'original_file_path': newDocument.filePath,
        'local_file_path': newLocalPath,
        'file_size_bytes': newDocument.sizeBytes,
        'file_type': newDocument.fileType.extension,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, uid],
    );
  }

  Future<void> replaceMaterialWithPath(
    String id,
    String newFilePath,
    String newFileName,
    int fileSizeBytes,
    String fileType,
  ) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final oldMaterial = await getMaterialById(id);
    if (oldMaterial != null) {
      final oldFile = File(oldMaterial.localFilePath);
      if (await oldFile.exists()) {
        await oldFile.delete();
      }
    }

    final appDirectory = await getApplicationDocumentsDirectory();
    final materialsDirectory = Directory(p.join(appDirectory.path, 'quiz_materials'));
    if (!await materialsDirectory.exists()) {
      await materialsDirectory.create(recursive: true);
    }

    final safeName = '${id}_${newFileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
    final destination = p.join(materialsDirectory.path, safeName);
    await File(newFilePath).copy(destination);

    await db.update(
      'quiz_material_submissions',
      {
        'file_name': newFileName,
        'original_file_path': newFilePath,
        'local_file_path': destination,
        'file_size_bytes': fileSizeBytes,
        'file_type': fileType,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, uid],
    );
  }

  Future<void> updateMaterialFileSize(String id, int fileSizeBytes) async {
    final db = await database;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    await db.update(
      'quiz_material_submissions',
      {
        'file_size_bytes': fileSizeBytes,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, uid],
    );
    debugPrint(
      '[MATERIAL_LOCAL_DB] UPDATED file_size_bytes for id=$id: $fileSizeBytes bytes',
    );
  }
}
