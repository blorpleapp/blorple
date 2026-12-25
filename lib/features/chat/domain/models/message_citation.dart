import 'dart:convert';

/// A passage of an indexed document (or saved memory) that was given to the
/// model while it wrote a reply. It is kept with the reply so the person can
/// open the source later.
///
/// This records what was *supplied* to the model, not a guarantee that the
/// model used or quoted it, and the interface says so.
class MessageCitation {
  static const String sourceTypeDocument = 'document';
  static const String sourceTypeMemory = 'memory';
  static const String sourceTypeNotice = 'notice';

  const MessageCitation({
    required this.filename,
    required this.excerpt,
    this.documentId,
    this.chunkId,
    this.page,
    this.section,
    this.headingPath,
    this.rowRange,
    this.sourceType = sourceTypeDocument,
    this.memoryType,
  });

  const MessageCitation.notice(String message)
      : filename = 'Retrieval notice',
        excerpt = message,
        documentId = null,
        chunkId = null,
        page = null,
        section = null,
        headingPath = null,
        rowRange = null,
        sourceType = sourceTypeNotice,
        memoryType = null;

  /// The [memoryType] of what an earlier chat was about.
  static const String chatSummaryType = 'Chat summary';

  final String filename;
  final String excerpt;
  final String? documentId;
  final String? chunkId;
  final int? page;
  final int? section;
  final String? headingPath;
  final String? rowRange;
  final String sourceType;
  final String? memoryType;

  bool get isMemory => sourceType == sourceTypeMemory;
  bool get isChatSummary => isMemory && memoryType == chatSummaryType;
  bool get isNotice => sourceType == sourceTypeNotice;

  /// Short label for a chip, e.g. `report.pdf, p. 3`,
  /// `guide.md · Setup > Android`, `sales.csv, rows 1-20`, or
  /// `Memory · Preference`.
  String get label {
    if (isChatSummary) return 'Earlier chat · $filename';
    if (isMemory) {
      if (memoryType != null && memoryType!.isNotEmpty) {
        return 'Memory · $memoryType';
      }
      return 'Saved memory';
    }
    if (headingPath != null && headingPath!.isNotEmpty) {
      if (page != null) return '$filename, p. $page · $headingPath';
      return '$filename · $headingPath';
    }
    if (rowRange != null && rowRange!.isNotEmpty) {
      return '$filename, rows $rowRange';
    }
    if (page != null) return '$filename, p. $page';
    if (section != null) return '$filename, section $section';
    return filename;
  }

  /// Detail subtitle shown in the citation bottom sheet.
  String? get locationDetail {
    if (isChatSummary) return 'Earlier chat';
    if (isMemory) {
      return memoryType != null && memoryType!.isNotEmpty
          ? 'Saved memory · $memoryType'
          : 'Saved memory';
    }
    if (headingPath != null && headingPath!.isNotEmpty) {
      return page != null ? 'Page $page · $headingPath' : headingPath;
    }
    if (rowRange != null && rowRange!.isNotEmpty) {
      return 'Rows $rowRange';
    }
    if (page != null) return 'Page $page';
    if (section != null) return 'Section $section';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'filename': filename,
        'excerpt': excerpt,
        if (documentId != null) 'documentId': documentId,
        if (chunkId != null) 'chunkId': chunkId,
        if (page != null) 'page': page,
        if (section != null) 'section': section,
        if (headingPath != null) 'headingPath': headingPath,
        if (rowRange != null) 'rowRange': rowRange,
        if (sourceType != sourceTypeDocument) 'sourceType': sourceType,
        if (memoryType != null) 'memoryType': memoryType,
      };

  String encode() => jsonEncode(toJson());

  /// Returns null for anything that is not a well-formed citation, so a damaged
  /// stored value never breaks showing a chat.
  static MessageCitation? tryDecode(String source) {
    try {
      final data = jsonDecode(source);
      if (data is! Map) return null;
      final filename = data['filename'];
      final excerpt = data['excerpt'];
      if (filename is! String || excerpt is! String) return null;
      return MessageCitation(
        filename: filename,
        excerpt: excerpt,
        documentId: data['documentId'] as String?,
        chunkId: data['chunkId'] as String?,
        page: data['page'] as int?,
        section: data['section'] as int?,
        headingPath: data['headingPath'] as String?,
        rowRange: data['rowRange'] as String?,
        sourceType: data['sourceType'] as String? ?? sourceTypeDocument,
        memoryType: data['memoryType'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is MessageCitation &&
      other.filename == filename &&
      other.excerpt == excerpt &&
      other.documentId == documentId &&
      other.chunkId == chunkId &&
      other.page == page &&
      other.section == section &&
      other.headingPath == headingPath &&
      other.rowRange == rowRange &&
      other.sourceType == sourceType &&
      other.memoryType == memoryType;

  @override
  int get hashCode => Object.hash(
        filename,
        excerpt,
        documentId,
        chunkId,
        page,
        section,
        headingPath,
        rowRange,
        sourceType,
        memoryType,
      );
}
