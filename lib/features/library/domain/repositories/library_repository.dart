import '../../data/models/library_material_model.dart';

abstract class LibraryRepository {
  Future<List<LibraryMaterialModel>> getAllMaterials();

  Future<LibraryMaterialModel?> getMaterialById(String id);

  Future<void> deleteMaterial(String id);

  Future<void> renameMaterial(String id, String newFileName);

  Future<void> replaceMaterial(
    String id,
    String newFilePath,
    String newFileName,
    int fileSizeBytes,
    String fileType,
  );
}
