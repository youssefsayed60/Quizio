import '../../data/models/library_material_model.dart';
import '../../domain/repositories/library_repository.dart';
import '../../../upload/data/services/material_storage_service.dart';
import '../../../upload/data/services/quiz_material_persistence_service.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  final QuizMaterialPersistenceService _persistenceService;
  final MaterialStorageService _materialStorageService;

  LibraryRepositoryImpl(
    this._persistenceService,
    this._materialStorageService,
  );

  @override
  Future<List<LibraryMaterialModel>> getAllMaterials() {
    return _persistenceService.getAllMaterials();
  }

  @override
  Future<LibraryMaterialModel?> getMaterialById(String id) {
    return _persistenceService.getMaterialById(id);
  }

  @override
  Future<void> deleteMaterial(String id) async {
    final material = await _persistenceService.getMaterialById(id);
    final supabasePath = material?.supabaseFilePath;
    if (supabasePath != null && supabasePath.trim().isNotEmpty) {
      await _materialStorageService.deleteMaterial(supabasePath);
    }
    await _persistenceService.deleteMaterial(id);
  }

  @override
  Future<void> renameMaterial(String id, String newFileName) {
    return _persistenceService.renameMaterial(id, newFileName);
  }

  @override
  Future<void> replaceMaterial(
    String id,
    String newFilePath,
    String newFileName,
    int fileSizeBytes,
    String fileType,
  ) {
    return _persistenceService.replaceMaterialWithPath(
      id,
      newFilePath,
      newFileName,
      fileSizeBytes,
      fileType,
    );
  }
}
