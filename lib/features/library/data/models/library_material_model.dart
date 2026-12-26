import 'package:equatable/equatable.dart';

class LibraryMaterialModel extends Equatable {
  final String id;
  final String fileName;
  final String localFilePath;
  final int fileSizeBytes;
  final String fileType;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String status;
  final String? supabaseFilePath;

  const LibraryMaterialModel({
    required this.id,
    required this.fileName,
    required this.localFilePath,
    required this.fileSizeBytes,
    required this.fileType,
    required this.createdAt,
    this.updatedAt,
    required this.status,
    this.supabaseFilePath,
  });

  double get sizeInMb => fileSizeBytes / (1024 * 1024);

  String get fileNameWithoutExtension {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0) return fileName;
    return fileName.substring(0, dotIndex);
  }

  LibraryMaterialModel copyWith({
    String? id,
    String? fileName,
    String? localFilePath,
    int? fileSizeBytes,
    String? fileType,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? status,
    String? supabaseFilePath,
  }) {
    return LibraryMaterialModel(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      localFilePath: localFilePath ?? this.localFilePath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      fileType: fileType ?? this.fileType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      supabaseFilePath: supabaseFilePath ?? this.supabaseFilePath,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fileName,
        localFilePath,
        fileSizeBytes,
        fileType,
        createdAt,
        updatedAt,
        status,
        supabaseFilePath,
      ];
}
