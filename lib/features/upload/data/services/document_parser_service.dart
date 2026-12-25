import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';
import 'package:uuid/uuid.dart';
import 'package:xml/xml.dart';

import '../../domain/errors/upload_exception.dart';
import '../../domain/repositories/upload_repository.dart';
import '../models/uploaded_document_model.dart';
import 'file_picker_service.dart';

/// Locally parses PDF, PPTX, DOCX, and image files into text and structural metadata.
class DocumentParserService {
  static const int _maxPdfOcrPages = 5;
  static const int _minDirectTextChars = 40;
  static const int _maxMultimodalInlineBytes = 20 * 1024 * 1024;

  final Uuid _uuid;

  DocumentParserService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  Future<UploadedDocumentModel> parse(
    PickedFilePayload payload, {
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  }) async {
    onProgress?.call(UploadOperationStage.readingDocument, 0.2);
    debugPrint(
      '[DocumentParser] Parsing ${payload.fileName} (${payload.fileType.extension}, enableOcr=$enableOcr)',
    );

    try {
      return switch (payload.fileType) {
        SupportedDocumentType.pdf =>
          await _parsePdf(payload, onProgress, enableOcr: enableOcr),
        SupportedDocumentType.pptx => await _parsePptx(payload, onProgress),
        SupportedDocumentType.docx => await _parseDocx(payload, onProgress),
        SupportedDocumentType.png ||
        SupportedDocumentType.jpg ||
        SupportedDocumentType.jpeg =>
          await _parseImage(payload, onProgress, enableOcr: enableOcr),
      };
    } on UploadException {
      rethrow;
    } catch (e) {
      throw DocumentParsingException(
        'Failed to parse ${payload.fileName}: $e',
        cause: e,
      );
    }
  }

  Future<UploadedDocumentModel> _parsePdf(
    PickedFilePayload payload,
    UploadProgressCallback? onProgress, {
    bool enableOcr = true,
  }) async {
    PdfDocument? document;
    try {
      final bytes = await _readBytesIfNeeded(payload);
      document = (!kIsWeb && payload.filePath.isNotEmpty)
          ? await PdfDocument.openFile(payload.filePath)
          : await PdfDocument.openData(
              bytes!,
              sourceName: payload.fileName,
            );

      final pageCount = document.pages.length;
      if (pageCount == 0) {
        throw const DocumentParsingException(
          'The PDF file contains no pages.',
        );
      }

      final buffer = StringBuffer();
      for (var i = 0; i < pageCount; i++) {
        final page = document.pages[i];
        final rawText = await page.loadText();
        final pageText = rawText?.fullText.trim() ?? '';
        if (pageText.isNotEmpty) {
          buffer.writeln('--- Page ${i + 1} ---');
          buffer.writeln(pageText);
        }
        final progress = 0.25 + (0.45 * ((i + 1) / pageCount));
        onProgress?.call(UploadOperationStage.readingDocument, progress);
      }

      var extractedText = buffer.toString().trim();
      var isOcrUsed = false;

      if (enableOcr && extractedText.length < _minDirectTextChars && !kIsWeb) {
        onProgress?.call(UploadOperationStage.runningOcr, 0.75);
        final ocrText = await _runPdfOcrFallback(document);
        if (ocrText.trim().length > extractedText.length) {
          extractedText = ocrText.trim();
          isOcrUsed = true;
        }
      }

      final needsMultimodal = extractedText.length < _minDirectTextChars;
      Uint8List? multimodalBytes;
      if (needsMultimodal && payload.sizeBytes <= _maxMultimodalInlineBytes) {
        multimodalBytes = bytes ?? await _readBytesFromPath(payload.filePath);
      }

      onProgress?.call(UploadOperationStage.readingDocument, 1.0);

      return UploadedDocumentModel(
        id: _uuid.v4(),
        fileName: payload.fileName,
        filePath: payload.filePath,
        fileType: payload.fileType,
        sizeBytes: payload.sizeBytes,
        unitCount: pageCount,
        extractedText: extractedText,
        isOcrUsed: isOcrUsed,
        requiresMultimodalFallback: needsMultimodal,
        rawBytes: multimodalBytes,
        uploadedAt: DateTime.now(),
      );
    } finally {
      await document?.dispose();
    }
  }

  Future<String> _runPdfOcrFallback(PdfDocument document) async {
    final buffer = StringBuffer();
    final pagesToScan = document.pages.length < _maxPdfOcrPages
        ? document.pages.length
        : _maxPdfOcrPages;
    final tempDir = await getTemporaryDirectory();

    for (var i = 0; i < pagesToScan; i++) {
      final page = document.pages[i];
      PdfImage? rendered;
      File? tempImageFile;
      try {
        rendered = await page.render(
          fullWidth: page.width * 2,
          fullHeight: page.height * 2,
          backgroundColor: 0xFFFFFFFF,
        );
        if (rendered == null) continue;

        final image = img.Image.fromBytes(
          width: rendered.width,
          height: rendered.height,
          bytes: rendered.pixels.buffer,
          bytesOffset: rendered.pixels.offsetInBytes,
          numChannels: 4,
          order: img.ChannelOrder.bgra,
        );
        final pngBytes = img.encodePng(image);

        tempImageFile = File(
          p.join(tempDir.path, 'quizio_ocr_${_uuid.v4()}_p${i + 1}.png'),
        );
        await tempImageFile.writeAsBytes(pngBytes, flush: true);

        final ocrText = await _extractTextWithTesseract(tempImageFile.path);
        if (ocrText.trim().isNotEmpty) {
          buffer.writeln('--- Page ${i + 1} ---');
          buffer.writeln(ocrText.trim());
        }
      } catch (e) {
        debugPrint('[DocumentParser] PDF page ${i + 1} OCR skipped: $e');
      } finally {
        rendered?.dispose();
        if (tempImageFile != null && await tempImageFile.exists()) {
          await tempImageFile.delete().catchError((_) => tempImageFile!);
        }
      }
    }

    return buffer.toString();
  }

  Future<UploadedDocumentModel> _parsePptx(
    PickedFilePayload payload,
    UploadProgressCallback? onProgress,
  ) async {
    final bytes = await _readBytesStrict(payload);
    final archive = ZipDecoder().decodeBytes(bytes);

    final slidePattern = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
    final slideFiles = <(int, ArchiveFile)>[];

    for (final file in archive.files) {
      if (!file.isFile) continue;
      final match = slidePattern.firstMatch(file.name);
      if (match != null) {
        final slideNumber = int.tryParse(match.group(1)!) ?? 0;
        slideFiles.add((slideNumber, file));
      }
    }

    slideFiles.sort((a, b) => a.$1.compareTo(b.$1));

    if (slideFiles.isEmpty) {
      throw const DocumentParsingException(
        'No slides could be found in this PPTX presentation.',
      );
    }

    final buffer = StringBuffer();
    for (var i = 0; i < slideFiles.length; i++) {
      final (slideNum, file) = slideFiles[i];
      final xmlContent = String.fromCharCodes(file.content as List<int>);
      final doc = XmlDocument.parse(xmlContent);

      final slideBuffer = StringBuffer();
      for (final paragraph in doc.findAllElements('p', namespaceUri: '*')) {
        final runs = paragraph
            .findAllElements('t', namespaceUri: '*')
            .map((e) => e.innerText)
            .join();
        if (runs.trim().isNotEmpty) {
          slideBuffer.writeln(runs.trim());
        }
      }

      final slideText = slideBuffer.toString().trim();
      if (slideText.isNotEmpty) {
        buffer.writeln('--- Slide $slideNum ---');
        buffer.writeln(slideText);
      }

      onProgress?.call(
        UploadOperationStage.readingDocument,
        0.3 + (0.65 * ((i + 1) / slideFiles.length)),
      );
    }

    final extractedText = buffer.toString().trim();
    if (extractedText.isEmpty) {
      throw const DocumentParsingException(
        'No readable text was found inside this PPTX presentation.',
      );
    }

    onProgress?.call(UploadOperationStage.readingDocument, 1.0);

    return UploadedDocumentModel(
      id: _uuid.v4(),
      fileName: payload.fileName,
      filePath: payload.filePath,
      fileType: payload.fileType,
      sizeBytes: payload.sizeBytes,
      unitCount: slideFiles.length,
      extractedText: extractedText,
      isOcrUsed: false,
      requiresMultimodalFallback: false,
      uploadedAt: DateTime.now(),
    );
  }

  Future<UploadedDocumentModel> _parseDocx(
    PickedFilePayload payload,
    UploadProgressCallback? onProgress,
  ) async {
    final bytes = await _readBytesStrict(payload);
    final archive = ZipDecoder().decodeBytes(bytes);

    final docFile = archive.findFile('word/document.xml');
    if (docFile == null) {
      throw const DocumentParsingException(
        'Invalid DOCX archive: missing word/document.xml.',
      );
    }

    final xmlContent = String.fromCharCodes(docFile.content as List<int>);
    final doc = XmlDocument.parse(xmlContent);

    final buffer = StringBuffer();
    var explicitPageBreaks = 0;

    for (final paragraph in doc.findAllElements('p', namespaceUri: '*')) {
      for (final br in paragraph.findAllElements('br', namespaceUri: '*')) {
        final typeAttr = br.getAttribute('type', namespaceUri: '*') ??
            br.getAttribute('w:type');
        if (typeAttr == 'page') {
          explicitPageBreaks++;
        }
      }
      explicitPageBreaks += paragraph
          .findAllElements('lastRenderedPageBreak', namespaceUri: '*')
          .length;

      final text = paragraph
          .findAllElements('t', namespaceUri: '*')
          .map((e) => e.innerText)
          .join()
          .trim();

      if (text.isNotEmpty) {
        buffer.writeln(text);
      }
    }

    final extractedText = buffer.toString().trim();
    if (extractedText.isEmpty) {
      throw const DocumentParsingException(
        'No readable text was found inside this DOCX document.',
      );
    }

    final unitCount = explicitPageBreaks > 0
        ? explicitPageBreaks + 1
        : (extractedText.length / 1800).ceil().clamp(1, 999);

    onProgress?.call(UploadOperationStage.readingDocument, 1.0);

    return UploadedDocumentModel(
      id: _uuid.v4(),
      fileName: payload.fileName,
      filePath: payload.filePath,
      fileType: payload.fileType,
      sizeBytes: payload.sizeBytes,
      unitCount: unitCount,
      extractedText: extractedText,
      isOcrUsed: false,
      requiresMultimodalFallback: false,
      uploadedAt: DateTime.now(),
    );
  }

  Future<UploadedDocumentModel> _parseImage(
    PickedFilePayload payload,
    UploadProgressCallback? onProgress, {
    bool enableOcr = true,
  }) async {
    debugPrint(
      '[DocumentParser] Parsing image: ${payload.fileName}, '
      'payload.sizeBytes=${payload.sizeBytes}',
    );
    String ocrText = '';
    if (enableOcr) {
      onProgress?.call(UploadOperationStage.runningOcr, 0.4);
      if (!kIsWeb && payload.filePath.isNotEmpty) {
        ocrText = await _extractTextWithTesseract(payload.filePath);
      }
      onProgress?.call(UploadOperationStage.runningOcr, 1.0);
    } else {
      onProgress?.call(UploadOperationStage.readingDocument, 1.0);
    }

    final trimmed = ocrText.trim();
    final needsMultimodal = trimmed.length < _minDirectTextChars;

    Uint8List? imageBytes = payload.bytes;
    if (needsMultimodal &&
        imageBytes == null &&
        payload.sizeBytes <= _maxMultimodalInlineBytes) {
      imageBytes = await _readBytesFromPath(payload.filePath);
    }

    final doc = UploadedDocumentModel(
      id: _uuid.v4(),
      fileName: payload.fileName,
      filePath: payload.filePath,
      fileType: payload.fileType,
      sizeBytes: payload.sizeBytes,
      unitCount: 1,
      extractedText: trimmed,
      isOcrUsed: trimmed.isNotEmpty,
      requiresMultimodalFallback: needsMultimodal,
      rawBytes: imageBytes,
      uploadedAt: DateTime.now(),
    );
    debugPrint(
      '[DocumentParser] Created UploadedDocumentModel: ${doc.fileName}, '
      'sizeBytes=${doc.sizeBytes}',
    );
    return doc;
  }

  Future<String> _extractTextWithTesseract(String imagePath) async {
    try {
      return await TesseractOcr.extractText(
        imagePath,
        config: const OCRConfig(
          language: 'eng+ara',
          engine: OCREngine.defaultEngine,
        ),
      );
    } catch (_) {
      try {
        return await TesseractOcr.extractText(
          imagePath,
          config: const OCRConfig(
            language: 'eng',
            engine: OCREngine.defaultEngine,
          ),
        );
      } catch (e) {
        debugPrint('[DocumentParser] OCR unavailable or failed: $e');
        return '';
      }
    }
  }

  Future<Uint8List> _readBytesStrict(PickedFilePayload payload) async {
    final bytes = await _readBytesIfNeeded(payload);
    if (bytes == null || bytes.isEmpty) {
      throw const DocumentParsingException('Unable to read file bytes.');
    }
    return bytes;
  }

  Future<Uint8List?> _readBytesIfNeeded(PickedFilePayload payload) async {
    if (payload.bytes != null) return payload.bytes;
    return _readBytesFromPath(payload.filePath);
  }

  Future<Uint8List?> _readBytesFromPath(String path) async {
    if (kIsWeb || path.isEmpty) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }
}
