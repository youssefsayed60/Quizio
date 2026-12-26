import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Document formats supported by the upload feature.
enum SupportedDocumentType {
  pdf(
    extension: 'pdf',
    mimeType: 'application/pdf',
    displayLabel: 'PDF',
    isSlideBased: false,
    isImage: false,
  ),
  pptx(
    extension: 'pptx',
    mimeType:
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    displayLabel: 'PPTX',
    isSlideBased: true,
    isImage: false,
  ),
  docx(
    extension: 'docx',
    mimeType:
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    displayLabel: 'DOCX',
    isSlideBased: false,
    isImage: false,
  ),
  png(
    extension: 'png',
    mimeType: 'image/png',
    displayLabel: 'PNG',
    isSlideBased: false,
    isImage: true,
  ),
  jpg(
    extension: 'jpg',
    mimeType: 'image/jpeg',
    displayLabel: 'JPG',
    isSlideBased: false,
    isImage: true,
  ),
  jpeg(
    extension: 'jpeg',
    mimeType: 'image/jpeg',
    displayLabel: 'JPEG',
    isSlideBased: false,
    isImage: true,
  );

  final String extension;
  final String mimeType;
  final String displayLabel;
  final bool isSlideBased;
  final bool isImage;

  const SupportedDocumentType({
    required this.extension,
    required this.mimeType,
    required this.displayLabel,
    required this.isSlideBased,
    required this.isImage,
  });

  static const List<String> allowedExtensions = [
    'pdf',
    'pptx',
    'docx',
    'png',
    'jpg',
    'jpeg',
  ];

  static SupportedDocumentType? tryFromExtension(String ext) {
    final normalized = ext.trim().toLowerCase().replaceFirst('.', '');
    for (final type in values) {
      if (type.extension == normalized) {
        return type;
      }
    }
    return null;
  }
}

/// Represents a validated, locally-parsed document ready for AI processing.
class UploadedDocumentModel extends Equatable {
  /// Maximum file size allowed by UI & pipeline (50 MB).
  static const int maxFileSizeBytes = 50 * 1024 * 1024;

  final String id;
  final String fileName;
  final String filePath;
  final SupportedDocumentType fileType;
  final int sizeBytes;
  final int unitCount;
  final String extractedText;
  final bool isOcrUsed;
  final bool requiresMultimodalFallback;
  final Uint8List? rawBytes;
  final DateTime uploadedAt;
  final String? localFilePath;
  final String? supabaseFilePath;

  const UploadedDocumentModel({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.fileType,
    required this.sizeBytes,
    required this.unitCount,
    required this.extractedText,
    required this.isOcrUsed,
    required this.requiresMultimodalFallback,
    required this.uploadedAt,
    this.rawBytes,
    this.localFilePath,
    this.supabaseFilePath,
  });

  double get sizeInMb => sizeBytes / (1024 * 1024);

  bool get hasExtractedText => extractedText.trim().isNotEmpty;

  bool get isSlideBased => fileType.isSlideBased;

  String get mimeType => fileType.mimeType;

  /// Base filename without extension, used as a clean fallback subject title.
  String get fileNameWithoutExtension {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0) return fileName;
    return fileName.substring(0, dotIndex).replaceAll('_', ' ');
  }

  UploadedDocumentModel copyWith({
    String? id,
    String? fileName,
    String? filePath,
    SupportedDocumentType? fileType,
    int? sizeBytes,
    int? unitCount,
    String? extractedText,
    bool? isOcrUsed,
    bool? requiresMultimodalFallback,
    Uint8List? rawBytes,
    DateTime? uploadedAt,
    String? localFilePath,
    String? supabaseFilePath,
  }) {
    return UploadedDocumentModel(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      fileType: fileType ?? this.fileType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      unitCount: unitCount ?? this.unitCount,
      extractedText: extractedText ?? this.extractedText,
      isOcrUsed: isOcrUsed ?? this.isOcrUsed,
      requiresMultimodalFallback:
          requiresMultimodalFallback ?? this.requiresMultimodalFallback,
      rawBytes: rawBytes ?? this.rawBytes,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      localFilePath: localFilePath ?? this.localFilePath,
      supabaseFilePath: supabaseFilePath ?? this.supabaseFilePath,
    );
  }

  Map<String, dynamic> toMetadataMap() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'fileType': fileType.extension,
      'sizeBytes': sizeBytes,
      'unitCount': unitCount,
      'isOcrUsed': isOcrUsed,
      'uploadedAt': uploadedAt.toIso8601String(),
      if (localFilePath != null) 'localFilePath': localFilePath,
      if (supabaseFilePath != null) 'supabaseFilePath': supabaseFilePath,
    };
  }

  @override
  List<Object?> get props => [
        id,
        fileName,
        filePath,
        fileType,
        sizeBytes,
        unitCount,
        extractedText,
        isOcrUsed,
        requiresMultimodalFallback,
        uploadedAt,
        localFilePath,
        supabaseFilePath,
      ];
}
