import 'embedding_service.dart';
import 'local_ocr_service.dart';
import 'scanned_pdf_reader.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:uuid/uuid.dart';

import '../features/rag/domain/document.dart';
import 'context_budget_manager.dart';

class DocumentParseError implements Exception {
  final String message;
  final Object? cause;

  const DocumentParseError(this.message, [this.cause]);

  @override
  String toString() => cause == null ? message : '$message: $cause';
}

/// Extracts the text of each page of a PDF.
///
/// Kept behind an interface so the PDF engine can be replaced (for example by
/// a permissively licensed PDFium binding) without touching chunking,
/// citations or retrieval. Implementations must return one string per page, in
/// page order, and throw on malformed or encrypted input.
abstract class PdfTextBackend {
  List<String> extractPages(List<int> bytes);
}

/// Default backend: Syncfusion Flutter PDF.
///
/// Its license (Syncfusion Community or commercial) is separate from this
/// project's MIT license; see `docs/DEPENDENCY_LICENSING.md`.
class SyncfusionPdfTextBackend implements PdfTextBackend {
  const SyncfusionPdfTextBackend();

  @override
  List<String> extractPages(List<int> bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      return List.generate(
        document.pages.count,
        (index) => extractor.extractText(
          startPageIndex: index,
          endPageIndex: index,
        ),
        growable: false,
      );
    } finally {
      document.dispose();
    }
  }
}

class _ExtractedPage {
  final int number;
  final String text;
  final bool usedOcr;
  final double? ocrConfidence;

  const _ExtractedPage(
    this.number,
    this.text, {
    this.usedOcr = false,
    this.ocrConfidence,
  });
}

class _MarkdownSection {
  final String headingPath;
  final String text;

  const _MarkdownSection({
    required this.headingPath,
    required this.text,
  });
}

class DocumentIngestionService {
  /// OCR pages with native confidence strictly below this threshold are flagged
  /// as needing user review. Pages with `null` confidence are never silently
  /// flagged or assigned a fabricated score.
  static const double lowOcrConfidenceThreshold = 0.70;
  static const int currentChunkMetadataVersion = 2;

  final Uuid _uuid;
  final ContextBudgetManager _tokenizer;
  final PdfTextBackend _pdf;
  final ScannedPdfReader? _scannedReader;

  DocumentIngestionService({
    Uuid uuid = const Uuid(),
    ContextBudgetManager? tokenizer,
    PdfTextBackend pdfBackend = const SyncfusionPdfTextBackend(),
    ScannedPdfReader? scannedPdfReader,
  })  : _uuid = uuid,
        _tokenizer = tokenizer ?? ContextBudgetManager(),
        _pdf = pdfBackend,
        _scannedReader = scannedPdfReader ?? ScannedPdfReader();

  Future<List<_ExtractedPage>> _extractPages(
    File file,
    String extension,
  ) async {
    try {
      switch (extension) {
        case '.txt':
        case '.md':
        case '.csv':
          return [_ExtractedPage(1, _decodeText(await file.readAsBytes()))];
        case '.pdf':
          final pages = _pdf.extractPages(await file.readAsBytes());
          return [
            for (var index = 0; index < pages.length; index++)
              _ExtractedPage(index + 1, pages[index]),
          ];
        default:
          throw DocumentParseError('Unsupported file type: $extension');
      }
    } on DocumentParseError {
      rethrow;
    } catch (error) {
      throw DocumentParseError('Could not extract document text.', error);
    }
  }

  /// Decodes UTF-8 (with or without a BOM) and falls back to Latin-1 so legacy
  /// Windows exports do not fail with an opaque extraction error.
  String _decodeText(List<int> bytes) {
    var start = 0;
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      start = 3;
    }
    final body = start == 0 ? bytes : bytes.sublist(start);
    try {
      return utf8.decode(body);
    } on FormatException {
      return latin1.decode(body);
    }
  }

  List<DocumentChunk> _chunkMarkdown(
    String documentId,
    String markdown, {
    int targetTokens = 450,
    int overlapTokens = 75,
  }) {
    if (targetTokens <= 0 ||
        overlapTokens < 0 ||
        overlapTokens >= targetTokens) {
      throw ArgumentError('Chunk token settings are invalid.');
    }

    final sections = _splitMarkdownSections(markdown);
    final chunks = <DocumentChunk>[];
    for (final section in sections) {
      final paragraphs = section.text
          .replaceAll('\r\n', '\n')
          .split(RegExp(r'\n\s*\n|(?<=[.!?])\s+(?=[A-Z0-9])'))
          .map((part) => part.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((part) => part.isNotEmpty)
          .toList(growable: false);
      var cursor = 0;
      while (cursor < paragraphs.length) {
        final selected = <String>[];
        var tokens = 0;
        var index = cursor;
        while (index < paragraphs.length) {
          final paragraphTokens = _tokenizer.estimateTokens(paragraphs[index]);
          if (selected.isNotEmpty && tokens + paragraphTokens > targetTokens) {
            break;
          }
          selected.add(paragraphs[index]);
          tokens += paragraphTokens;
          index++;
        }
        if (selected.isEmpty) {
          selected.add(paragraphs[cursor]);
          index = cursor + 1;
          tokens = _tokenizer.estimateTokens(paragraphs[cursor]);
        }
        final content = selected.join('\n\n');
        final hasHeading = section.headingPath.isNotEmpty;
        chunks.add(
          DocumentChunk(
            id: _uuid.v4(),
            documentId: documentId,
            content: content,
            index: chunks.length,
            metadata: {
              'sourceType': DocumentChunk.sourceTypeDocument,
              'section': chunks.length + 1,
              if (hasHeading) 'headingPath': section.headingPath,
              'tokenCount': tokens,
              'citation': hasHeading
                  ? section.headingPath
                  : 'Section ${chunks.length + 1}',
            },
          ),
        );

        var retainedTokens = 0;
        var nextCursor = index;
        while (nextCursor > cursor + 1 && retainedTokens < overlapTokens) {
          nextCursor--;
          retainedTokens += _tokenizer.estimateTokens(paragraphs[nextCursor]);
        }
        cursor = nextCursor > cursor ? nextCursor : index;
      }
    }
    return chunks;
  }

  List<_MarkdownSection> _splitMarkdownSections(String markdown) {
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    final headingPattern = RegExp(r'^(#{1,6})\s+(.+?)\s*#*$');
    final fencePattern = RegExp(r'^\s*(```|~~~)');
    final headingStack = <({int level, String title})>[];
    final sections = <_MarkdownSection>[];
    final currentLines = <String>[];
    var currentPath = '';
    var hasBodySinceHeading = false;
    String? activeFence;

    void flushCurrent() {
      final text = currentLines.join('\n').trim();
      if (text.isNotEmpty) {
        sections.add(_MarkdownSection(headingPath: currentPath, text: text));
      }
      currentLines.clear();
      hasBodySinceHeading = false;
    }

    for (final line in lines) {
      final fenceMatch = fencePattern.firstMatch(line);
      if (fenceMatch != null) {
        final marker = fenceMatch.group(1)!;
        if (activeFence == null) {
          activeFence = marker;
        } else if (activeFence == marker) {
          activeFence = null;
        }
        currentLines.add(line);
        hasBodySinceHeading = true;
        continue;
      }

      if (activeFence == null) {
        final headingMatch = headingPattern.firstMatch(line);
        if (headingMatch != null) {
          final level = headingMatch.group(1)!.length;
          final title = headingMatch.group(2)!.trim();
          if (hasBodySinceHeading) {
            flushCurrent();
          } else {
            currentLines.clear();
          }
          while (headingStack.isNotEmpty && headingStack.last.level >= level) {
            headingStack.removeLast();
          }
          headingStack.add((level: level, title: title));
          currentPath = headingStack.map((entry) => entry.title).join(' > ');
          currentLines.add(line);
          continue;
        }
      }

      if (line.trim().isNotEmpty) {
        hasBodySinceHeading = true;
      }
      currentLines.add(line);
    }

    flushCurrent();
    return sections;
  }

  List<DocumentChunk> _chunkCsv(
    String documentId,
    String csvText, {
    int targetTokens = 450,
  }) {
    if (targetTokens <= 0) {
      throw ArgumentError('Chunk token settings are invalid.');
    }
    final rows = _parseCsvRows(csvText)
        .where((row) => row.trim().isNotEmpty)
        .toList(growable: false);
    if (rows.isEmpty) return const [];

    if (rows.length == 1) {
      final tokens = _tokenizer.estimateTokens(rows.first);
      return [
        DocumentChunk(
          id: _uuid.v4(),
          documentId: documentId,
          content: rows.first,
          index: 0,
          metadata: {
            'sourceType': DocumentChunk.sourceTypeDocument,
            'section': 1,
            'rowStart': 1,
            'rowEnd': 1,
            'rowRange': '1',
            'tokenCount': tokens,
            'citation': 'Rows 1',
          },
        ),
      ];
    }

    final header = rows.first;
    final headerTokens = _tokenizer.estimateTokens(header);
    final dataRows = rows.sublist(1);
    final chunks = <DocumentChunk>[];

    var cursor = 0;
    while (cursor < dataRows.length) {
      final selected = <String>[header];
      var tokens = headerTokens;
      final rowStart = cursor + 1; // 1-based data row index
      var rowEnd = rowStart;
      var index = cursor;

      while (index < dataRows.length) {
        final row = dataRows[index];
        final rowTokens = _tokenizer.estimateTokens(row);
        if (selected.length > 1 && tokens + rowTokens > targetTokens) {
          break;
        }
        selected.add(row);
        tokens += rowTokens;
        rowEnd = index + 1;
        index++;
      }

      final range = rowStart == rowEnd ? '$rowStart' : '$rowStart-$rowEnd';
      chunks.add(
        DocumentChunk(
          id: _uuid.v4(),
          documentId: documentId,
          content: selected.join('\n'),
          index: chunks.length,
          metadata: {
            'sourceType': DocumentChunk.sourceTypeDocument,
            'section': chunks.length + 1,
            'rowStart': rowStart,
            'rowEnd': rowEnd,
            'rowRange': range,
            'tokenCount': tokens,
            'citation': 'Rows $range',
          },
        ),
      );
      cursor = index > cursor ? index : cursor + 1;
    }

    return chunks;
  }

  /// Splits CSV text into logical record strings, keeping newlines inside
  /// double-quoted fields attached to their owning row.
  List<String> _parseCsvRows(String input) {
    final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rows = <String>[];
    final current = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (ch == '"') {
        current.write(ch);
        if (inQuotes && i + 1 < normalized.length && normalized[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == '\n' && !inQuotes) {
        rows.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    if (current.isNotEmpty) {
      rows.add(current.toString());
    }
    return rows;
  }

  List<DocumentChunk> _chunkPages(
    String documentId,
    List<_ExtractedPage> pages, {
    bool paged = true,
    int targetTokens = 450,
    int overlapTokens = 75,
  }) {
    if (targetTokens <= 0 ||
        overlapTokens < 0 ||
        overlapTokens >= targetTokens) {
      throw ArgumentError('Chunk token settings are invalid.');
    }
    final chunks = <DocumentChunk>[];
    for (final page in pages) {
      final paragraphs = page.text
          .replaceAll('\r\n', '\n')
          .split(RegExp(r'\n\s*\n|(?<=[.!?])\s+(?=[A-Z0-9])'))
          .map((part) => part.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((part) => part.isNotEmpty)
          .toList(growable: false);
      final needsReview = page.usedOcr &&
          page.ocrConfidence != null &&
          page.ocrConfidence! < lowOcrConfidenceThreshold;
      var cursor = 0;
      while (cursor < paragraphs.length) {
        final selected = <String>[];
        var tokens = 0;
        var index = cursor;
        while (index < paragraphs.length) {
          final paragraphTokens = _tokenizer.estimateTokens(paragraphs[index]);
          if (selected.isNotEmpty && tokens + paragraphTokens > targetTokens) {
            break;
          }
          selected.add(paragraphs[index]);
          tokens += paragraphTokens;
          index++;
        }
        if (selected.isEmpty) {
          selected.add(paragraphs[cursor]);
          index = cursor + 1;
          tokens = _tokenizer.estimateTokens(paragraphs[cursor]);
        }
        final content = selected.join('\n\n');
        chunks.add(
          DocumentChunk(
            id: _uuid.v4(),
            documentId: documentId,
            content: content,
            index: chunks.length,
            // Only paginated formats have real page numbers. Plain text is
            // cited by excerpt number so the model never claims "page 1".
            metadata: {
              'sourceType': DocumentChunk.sourceTypeDocument,
              if (paged) 'page': page.number else 'section': chunks.length + 1,
              'tokenCount': tokens,
              'citation': paged
                  ? 'Page ${page.number}'
                  : 'Section ${chunks.length + 1}',
              if (page.usedOcr) 'ocr': true,
              if (page.usedOcr && page.ocrConfidence != null)
                'ocrConfidence': page.ocrConfidence,
              if (needsReview) 'needsReview': true,
            },
          ),
        );

        var retainedTokens = 0;
        var nextCursor = index;
        while (nextCursor > cursor + 1 && retainedTokens < overlapTokens) {
          nextCursor--;
          retainedTokens += _tokenizer.estimateTokens(paragraphs[nextCursor]);
        }
        cursor = nextCursor > cursor ? nextCursor : index;
      }
    }
    return chunks;
  }

  /// [onOcrProgress] reports (pagesDone, pagesTotal) when a scanned PDF has to
  /// be read with OCR, which is much slower than reading selectable text.
  Future<Map<String, dynamic>> ingestFile(
    File file, {
    String? documentIdOverride,
    void Function(int done, int total)? onOcrProgress,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() == true) {
      throw const IndexingCancelledError();
    }
    if (!await file.exists()) {
      throw const DocumentParseError('The selected document no longer exists.');
    }
    final extension = p.extension(file.path).toLowerCase();
    final filename = p.basename(file.path);
    var pages = await _extractPages(file, extension);
    var usedOcr = false;
    if (pages.every((page) => page.text.trim().isEmpty)) {
      final reader = _scannedReader;
      if (extension != '.pdf' || reader == null || !reader.isSupported) {
        throw DocumentParseError(
          extension == '.pdf'
              ? 'No selectable text was found. Reading scanned PDFs with OCR '
                  'is available on Android only.'
              : 'No selectable text was found in this document.',
        );
      }
      // A scanned PDF has no text layer, so each page is read as an image.
      try {
        final ocrPages = await reader.readPagesWithConfidence(
          file.path,
          onProgress: onOcrProgress,
          isCancelled: isCancelled,
        );
        pages = [
          for (final ocrPage in ocrPages)
            _ExtractedPage(
              ocrPage.pageNumber,
              ocrPage.text,
              usedOcr: true,
              ocrConfidence: ocrPage.confidence,
            ),
        ];
        usedOcr = true;
      } on IndexingCancelledError {
        rethrow;
      } on OcrError catch (error) {
        throw DocumentParseError(
          'This looks like a scanned PDF and reading it failed: '
          '${error.message}',
          error,
        );
      }
      if (pages.every((page) => page.text.trim().isEmpty)) {
        throw const DocumentParseError(
          'No text could be read from this scanned PDF, even with OCR. '
          'The scan may be too faint or in an unsupported script.',
        );
      }
    } else if (extension == '.pdf') {
      // Some pages have text and some are scans: read only the scans.
      final blank = [
        for (var index = 0; index < pages.length; index++)
          if (pages[index].text.trim().isEmpty) index,
      ];
      final reader = _scannedReader;
      if (blank.isNotEmpty && reader != null && reader.isSupported) {
        try {
          final ocrPages = await reader.readPagesWithConfidence(
            file.path,
            only: blank,
            onProgress: onOcrProgress,
            isCancelled: isCancelled,
          );
          for (var index = 0; index < ocrPages.length; index++) {
            final ocrPage = ocrPages[index];
            if (ocrPage.text.isEmpty) continue;
            pages[blank[index]] = _ExtractedPage(
              blank[index] + 1,
              ocrPage.text,
              usedOcr: true,
              ocrConfidence: ocrPage.confidence,
            );
            usedOcr = true;
          }
        } on IndexingCancelledError {
          rethrow;
        } catch (error) {
          // Also when ML Kit is refused: the typed pages are still worth having.
          debugPrint('Reading the scanned pages failed: $error');
        }
      }
    }

    if (isCancelled?.call() == true) {
      throw const IndexingCancelledError();
    }

    final documentId = documentIdOverride ?? _uuid.v4();
    final List<DocumentChunk> chunks;
    if (extension == '.md') {
      chunks = _chunkMarkdown(documentId, pages.single.text);
    } else if (extension == '.csv') {
      chunks = _chunkCsv(documentId, pages.single.text);
    } else {
      chunks = _chunkPages(documentId, pages, paged: extension == '.pdf');
    }

    final ocrPageConfidences = <String, double>{
      for (final page in pages)
        if (page.usedOcr && page.ocrConfidence != null)
          '${page.number}': page.ocrConfidence!,
    };
    final ocrNeedsReviewPages = <int>[
      for (final page in pages)
        if (page.usedOcr &&
            page.ocrConfidence != null &&
            page.ocrConfidence! < lowOcrConfidenceThreshold)
          page.number,
    ];
    final ocrPages = <int>[
      for (final page in pages)
        if (page.usedOcr) page.number,
    ];

    final document = IngestedDocument(
      id: documentId,
      title: p.basenameWithoutExtension(filename),
      filename: filename,
      totalChunks: chunks.length,
      sizeBytes: await file.length(),
      ingestedAt: DateTime.now(),
      metadata: {
        'sourceType': DocumentChunk.sourceTypeDocument,
        'format': extension.replaceFirst('.', ''),
        'pageCount': pages.length,
        'sourcePath': file.path,
        if (usedOcr) 'ocr': true,
        if (ocrPages.isNotEmpty) 'ocrPages': ocrPages,
        if (ocrPageConfidences.isNotEmpty)
          'ocrPageConfidences': ocrPageConfidences,
        if (ocrNeedsReviewPages.isNotEmpty)
          'ocrNeedsReviewPages': ocrNeedsReviewPages,
        'schemaVersion': 2,
        'chunkMetadataVersion': currentChunkMetadataVersion,
      },
    );
    return {'document': document, 'chunks': chunks};
  }
}
