import '../../data/models/library_material_model.dart';
import '../repositories/library_repository.dart';

class GetAllMaterialsUseCase {
  final LibraryRepository _repository;

  GetAllMaterialsUseCase(this._repository);

  Future<List<LibraryMaterialModel>> call() {
    return _repository.getAllMaterials();
  }
}
