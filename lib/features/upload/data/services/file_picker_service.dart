import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../domain/errors/upload_exception.dart';
import '../models/uploaded_document_model.dart';

/// Validated raw file payload returned before content parsing.
class PickedFilePayload {
  final String fileName;
  final String filePath;
  final SupportedDocumentType fileType;
  final int sizeBytes;
  final Uint8List? bytes;

  const PickedFilePayload({
    required this.fileName,
    required this.filePath,
    required this.fileType,
    required this.sizeBytes,
    this.bytes,
  });
}

/// Handles selecting single or multiple files/images and validating extension and size limits.
class FilePickerService {
  final ImagePicker _imagePicker;

  FilePickerService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  /// Opens the OS file picker allowing one or multiple supported documents.
  /// Returns an empty list when the user cancels.
  Future<List<PickedFilePayload>> pickDocuments({
    bool allowMultiple = true,
  }) async {
    const typeGroup = XTypeGroup(
      label: 'Study Documents',
      extensions: SupportedDocumentType.allowedExtensions,
    );

    final List<XFile> files;
    if (allowMultiple) {
      files = await openFiles(acceptedTypeGroups: [typeGroup]);
    } else {
      final single = await openFile(acceptedTypeGroups: [typeGroup]);
      files = single != null ? [single] : const [];
    }

    if (files.isEmpty) return const [];

    final payloads = <PickedFilePayload>[];
    for (final file in files) {
      payloads.add(
        await validateAndBuildPayload(
          filePath: file.path,
          fileName: file.name,
          xFile: file,
        ),
      );
    }
    return payloads;
  }

  /// Opens the gallery (multi-select supported) or camera to pick PNG/JPG study images.
  /// Returns an empty list when the user cancels.
  Future<List<PickedFilePayload>> pickImages({
    required bool fromCamera,
    bool allowMultiple = true,
  }) async {
    final List<XFile> images;
    if (fromCamera || !allowMultiple) {
      final single = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 95,
      );
      images = single != null ? [single] : const [];
    } else {
      images = await _imagePicker.pickMultiImage(imageQuality: 95);
    }

    if (images.isEmpty) return const [];

    final payloads = <PickedFilePayload>[];
    for (final image in images) {
      payloads.add(
        await validateAndBuildPayload(
          filePath: image.path,
          fileName: image.name,
          xFile: image,
        ),
      );
    }
    return payloads;
  }

  /// Validates a dropped, shared, or picked file against format and 50 MB limits.
  Future<PickedFilePayload> validateAndBuildPayload({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    XFile? xFile,
  }) async {
    final resolvedName = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : p.basename(filePath);

    final rawExt = p.extension(resolvedName).replaceFirst('.', '').toLowerCase();
    final docType = SupportedDocumentType.tryFromExtension(rawExt);
    if (docType == null) {
      throw UnsupportedFileFormatException(rawExt.isEmpty ? 'unknown' : rawExt);
    }

    Uint8List? resolvedBytes = bytes;
    int sizeBytes;

    if (resolvedBytes != null) {
      sizeBytes = resolvedBytes.lengthInBytes;
      debugPrint('[FilePicker] Using provided bytes: $sizeBytes bytes');
    } else if (xFile != null) {
      sizeBytes = await xFile.length();
      debugPrint('[FilePicker] XFile.length() returned: $sizeBytes bytes');
      if (sizeBytes <= 0 ||
          kIsWeb ||
          docType == SupportedDocumentType.pptx ||
          docType == SupportedDocumentType.docx ||
          docType.isImage) {
        resolvedBytes = await xFile.readAsBytes();
        debugPrint('[FilePicker] Read bytes from XFile: ${resolvedBytes.length} bytes');
        if (sizeBytes <= 0) {
          sizeBytes = resolvedBytes.lengthInBytes;
          debugPrint('[FilePicker] Using readBytes length: $sizeBytes bytes');
        }
      }
    } else if (!kIsWeb && filePath.isNotEmpty) {
      final ioFile = File(filePath);
      if (!await ioFile.exists()) {
        throw const DocumentParsingException(
          'The selected file could not be found on this device.',
        );
      }
      sizeBytes = await ioFile.length();
      debugPrint('[FilePicker] File.length() returned: $sizeBytes bytes');
    } else {
      throw const DocumentParsingException(
        'Could not access the selected file data.',
      );
    }

    debugPrint('[FilePicker] Final sizeBytes for $resolvedName: $sizeBytes bytes');

    if (sizeBytes <= 0) {
      throw const DocumentParsingException('The selected file is empty.');
    }

    if (sizeBytes > UploadedDocumentModel.maxFileSizeBytes) {
      throw FileTooLargeException(
        sizeBytes: sizeBytes,
        maxBytes: UploadedDocumentModel.maxFileSizeBytes,
      );
    }

    return PickedFilePayload(
      fileName: resolvedName,
      filePath: filePath,
      fileType: docType,
      sizeBytes: sizeBytes,
      bytes: resolvedBytes,
    );
  }
}
