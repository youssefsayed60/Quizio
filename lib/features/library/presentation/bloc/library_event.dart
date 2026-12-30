import 'package:equatable/equatable.dart';

sealed class LibraryEvent extends Equatable {
  const LibraryEvent();

  @override
  List<Object?> get props => [];
}

final class LoadMaterialsRequested extends LibraryEvent {
  const LoadMaterialsRequested();
}

final class SearchQueryChanged extends LibraryEvent {
  final String query;

  const SearchQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

final class ExtensionFilterChanged extends LibraryEvent {
  /// Null represents "All".
  final String? extension;

  const ExtensionFilterChanged(this.extension);

  @override
  List<Object?> get props => [extension];
}

final class DeleteMaterialRequested extends LibraryEvent {
  final String id;

  const DeleteMaterialRequested(this.id);

  @override
  List<Object?> get props => [id];
}

final class RenameMaterialRequested extends LibraryEvent {
  final String id;
  final String newFileName;

  const RenameMaterialRequested(this.id, this.newFileName);

  @override
  List<Object?> get props => [id, newFileName];
}

final class ReplaceMaterialRequested extends LibraryEvent {
  final String id;
  final String newFilePath;
  final String newFileName;
  final int fileSizeBytes;
  final String fileType;

  const ReplaceMaterialRequested(
    this.id,
    this.newFilePath,
    this.newFileName,
    this.fileSizeBytes,
    this.fileType,
  );

  @override
  List<Object?> get props => [id, newFilePath, newFileName, fileSizeBytes, fileType];
}

final class PreviewMaterialRequested extends LibraryEvent {
  final String localFilePath;

  const PreviewMaterialRequested(this.localFilePath);

  @override
  List<Object?> get props => [localFilePath];
}
