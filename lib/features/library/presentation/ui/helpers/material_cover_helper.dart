import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:xml/xml.dart';

/// Generates, caches, and loads cover previews (first page / image) for library materials.
class MaterialCoverHelper {
  MaterialCoverHelper._();

  static final Map<String, Future<CoverPreviewResult?>> _inFlight = {};

  static Future<CoverPreviewResult?> getCoverPreview({
    required String materialId,
    required String localFilePath,
    required String fileType,
  }) {
    final key = '${materialId}_${fileType}_$localFilePath';
    return _inFlight.putIfAbsent(
      key,
      () => _resolveCover(
        materialId: materialId,
        localFilePath: localFilePath,
        fileType: fileType.trim().toLowerCase(),
      ),
    );
  }

  static Future<CoverPreviewResult?> _resolveCover({
    required String materialId,
    required String localFilePath,
    required String fileType,
  }) async {
    if (kIsWeb || localFilePath.trim().isEmpty) return null;
    final sourceFile = File(localFilePath);
    if (!await sourceFile.exists()) return null;

    // Images can be displayed directly from disk.
    if (fileType == 'png' || fileType == 'jpg' || fileType == 'jpeg') {
      return CoverPreviewResult(imageFile: sourceFile);
    }

    final cacheDir = await getTemporaryDirectory();
    final coversDir = Directory(p.join(cacheDir.path, 'quizio_covers'));
    if (!await coversDir.exists()) {
      await coversDir.create(recursive: true);
    }

    final safeId = materialId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final cachedImage = File(p.join(coversDir.path, '${safeId}_cover.png'));
    if (await cachedImage.exists() && await cachedImage.length() > 0) {
      return CoverPreviewResult(imageFile: cachedImage);
    }

    if (fileType == 'pdf') {
      return _renderPdfFirstPage(sourceFile, cachedImage);
    }

    if (fileType == 'pptx' || fileType == 'docx') {
      return _extractOfficeCoverOrSnippet(sourceFile, cachedImage, fileType);
    }

    return null;
  }

  static Future<CoverPreviewResult?> _renderPdfFirstPage(
    File pdfFile,
    File targetPng,
  ) async {
    PdfDocument? document;
    PdfImage? rendered;
    try {
      document = await PdfDocument.openFile(pdfFile.path);
      if (document.pages.isEmpty) return null;
      final page = document.pages.first;
      const targetWidth = 220.0;
      final scale = targetWidth / page.width;
      rendered = await page.render(
        fullWidth: targetWidth,
        fullHeight: (page.height * scale).clamp(120.0, 420.0),
        backgroundColor: 0xFFFFFFFF,
      );
      if (rendered == null) return null;

      final image = img.Image.fromBytes(
        width: rendered.width,
        height: rendered.height,
        bytes: rendered.pixels.buffer,
        bytesOffset: rendered.pixels.offsetInBytes,
        numChannels: 4,
        order: img.ChannelOrder.bgra,
      );
      final pngBytes = img.encodePng(image);
      await targetPng.writeAsBytes(pngBytes, flush: true);
      return CoverPreviewResult(imageFile: targetPng);
    } catch (_) {
      return null;
    } finally {
      rendered?.dispose();
      await document?.dispose();
    }
  }

  static Future<CoverPreviewResult?> _extractOfficeCoverOrSnippet(
    File officeFile,
    File targetImage,
    String fileType,
  ) async {
    try {
      final bytes = await officeFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // 1. Use embedded Office thumbnail if present (e.g. docProps/thumbnail.jpeg).
      for (final file in archive.files) {
        if (!file.isFile) continue;
        final lower = file.name.toLowerCase();
        if (lower.startsWith('docprops/thumbnail.') &&
            (lower.endsWith('.jpg') ||
                lower.endsWith('.jpeg') ||
                lower.endsWith('.png'))) {
          final content = Uint8List.fromList(file.content as List<int>);
          if (content.isNotEmpty) {
            await targetImage.writeAsBytes(content, flush: true);
            return CoverPreviewResult(imageFile: targetImage);
          }
        }
      }

      // 2. Otherwise extract opening text lines from slide 1 or word/document.xml
      // to render a crisp first-page document preview card.
      final targetXml =
          fileType == 'pptx' ? 'ppt/slides/slide1.xml' : 'word/document.xml';
      final xmlFile = archive.findFile(targetXml);
      if (xmlFile == null) return null;

      final xmlStr = String.fromCharCodes(xmlFile.content as List<int>);
      final doc = XmlDocument.parse(xmlStr);
      final lines = <String>[];
      for (final paragraph in doc.findAllElements('p', namespaceUri: '*')) {
        final text = paragraph
            .findAllElements('t', namespaceUri: '*')
            .map((e) => e.innerText)
            .join()
            .trim();
        if (text.isNotEmpty) {
          lines.add(text);
          if (lines.length >= 6) break;
        }
      }

      if (lines.isEmpty) return null;
      return CoverPreviewResult(previewLines: lines);
    } catch (_) {
      return null;
    }
  }
}

class CoverPreviewResult {
  final File? imageFile;
  final List<String> previewLines;

  const CoverPreviewResult({
    this.imageFile,
    this.previewLines = const [],
  });
}
