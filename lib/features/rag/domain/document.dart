class DocumentChunk {
  static const String sourceTypeDocument = 'document';
  static const String sourceTypeMemory = 'memory';
  static const String chatSummaryType = 'chatSummary';

  final String id;
  final String documentId;
  final String content;
  final int index;
  final Map<String, dynamic> metadata;

  const DocumentChunk({
    required this.id,
    required this.documentId,
    required this.content,
    required this.index,
    this.metadata = const {},
  });

  String get sourceType =>
      (metadata['sourceType'] as String?) ?? sourceTypeDocument;

  bool get isMemory => sourceType == sourceTypeMemory;

  /// Counts as a memory too.
  bool get isChatSummary => metadata['memoryType'] == chatSummaryType;

  String? get headingPath {
    final raw = metadata['headingPath'];
    return raw is String && raw.isNotEmpty ? raw : null;
  }

  String? get rowRange {
    final raw = metadata['rowRange'];
    return raw is String && raw.isNotEmpty ? raw : null;
  }

  double? get ocrConfidence {
    final raw = metadata['ocrConfidence'];
    return raw is num && raw.isFinite ? raw.toDouble() : null;
  }

  bool get needsReview => metadata['needsReview'] == true;

  Map<String, dynamic> toJson() => {
        'id': id,
        'documentId': documentId,
        'content': content,
        'index': index,
        'metadata': metadata,
      };

  factory DocumentChunk.fromJson(Map<String, dynamic> json) => DocumentChunk(
        id: json['id'],
        documentId: json['documentId'],
        content: json['content'],
        index: json['index'],
        metadata: json['metadata'] is Map
            ? Map<String, dynamic>.from(json['metadata'] as Map)
            : const {},
      );
}

class IngestedDocument {
  final String id;
  final String title;
  final String filename;
  final int totalChunks;
  final int sizeBytes;
  final DateTime ingestedAt;
  final Map<String, dynamic> metadata;

  const IngestedDocument({
    required this.id,
    required this.title,
    required this.filename,
    required this.totalChunks,
    required this.sizeBytes,
    required this.ingestedAt,
    this.metadata = const {},
  });

  String get sourceType =>
      (metadata['sourceType'] as String?) ?? DocumentChunk.sourceTypeDocument;

  bool get isMemory => sourceType == DocumentChunk.sourceTypeMemory;

  /// Counts as a memory too.
  bool get isChatSummary =>
      metadata['memoryType'] == DocumentChunk.chatSummaryType;

  String? get projectId {
    final raw = metadata['projectId'];
    return raw is String && raw.isNotEmpty ? raw : null;
  }

  String? get sourcePath {
    final raw = metadata['sourcePath'];
    return raw is String && raw.isNotEmpty ? raw : null;
  }

  String? get embeddingModelId {
    final raw = metadata['embeddingModelId'];
    return raw is String && raw.isNotEmpty ? raw : null;
  }

  String? get retrievalModeName {
    final raw = metadata['retrievalMode'];
    return raw is String && raw.isNotEmpty ? raw : null;
  }

  int get schemaVersion => (metadata['schemaVersion'] as num?)?.toInt() ?? 1;

  int get chunkMetadataVersion =>
      (metadata['chunkMetadataVersion'] as num?)?.toInt() ?? 1;

  bool get needsMetadataReindex => !isMemory && chunkMetadataVersion < 2;

  /// True when this document was indexed with a different embedding model than
  /// [activeEmbeddingModelId] while semantic/hybrid retrieval is active.
  bool needsModelReindex(String? activeEmbeddingModelId) {
    if (isMemory) return false;
    if (activeEmbeddingModelId == null || activeEmbeddingModelId.isEmpty) {
      return false;
    }
    return embeddingModelId != activeEmbeddingModelId;
  }

  /// True when this document should be re-indexed for the active retrieval
  /// setup (either stale chunk metadata or a switched embedding model).
  bool needsReindexFor({
    required bool requiresEmbedding,
    required String? activeEmbeddingModelId,
  }) {
    if (isMemory) return false;
    if (needsMetadataReindex) return true;
    if (requiresEmbedding) {
      return needsModelReindex(activeEmbeddingModelId);
    }
    return false;
  }

  /// Per-page OCR confidence scores (1-based page number -> 0.0..1.0).
  /// Only contains pages where native OCR reported a confidence score.
  Map<int, double> get ocrPageConfidences {
    final raw = metadata['ocrPageConfidences'];
    if (raw is! Map) return const {};
    final parsed = <int, double>{};
    for (final entry in raw.entries) {
      final page = int.tryParse(entry.key.toString());
      final value = entry.value;
      if (page != null && value is num && value.isFinite) {
        parsed[page] = value.toDouble();
      }
    }
    return parsed;
  }

  /// 1-based page numbers flagged as low-confidence OCR needing review.
  List<int> get ocrNeedsReviewPages {
    final raw = metadata['ocrNeedsReviewPages'];
    if (raw is! List) return const [];
    return raw.whereType<num>().map((n) => n.toInt()).toList(growable: false);
  }

  bool get hasPagesNeedingReview => ocrNeedsReviewPages.isNotEmpty;

  /// 1-based PDF pages no text was read from, so answers cannot use them.
  List<int> get pagesWithoutText {
    final raw = metadata['pagesWithoutText'];
    if (raw is! List) return const [];
    return raw.whereType<num>().map((n) => n.toInt()).toList(growable: false);
  }

  IngestedDocument copyWith({
    String? id,
    String? title,
    String? filename,
    int? totalChunks,
    int? sizeBytes,
    DateTime? ingestedAt,
    Map<String, dynamic>? metadata,
  }) =>
      IngestedDocument(
        id: id ?? this.id,
        title: title ?? this.title,
        filename: filename ?? this.filename,
        totalChunks: totalChunks ?? this.totalChunks,
        sizeBytes: sizeBytes ?? this.sizeBytes,
        ingestedAt: ingestedAt ?? this.ingestedAt,
        metadata: metadata ?? this.metadata,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filename': filename,
        'totalChunks': totalChunks,
        'sizeBytes': sizeBytes,
        'ingestedAt': ingestedAt.toIso8601String(),
        'metadata': metadata,
      };

  factory IngestedDocument.fromJson(Map<String, dynamic> json) =>
      IngestedDocument(
        id: json['id'],
        title: json['title'],
        filename: json['filename'],
        totalChunks: json['totalChunks'],
        sizeBytes: json['sizeBytes'],
        ingestedAt: DateTime.parse(json['ingestedAt']),
        metadata: json['metadata'] is Map
            ? Map<String, dynamic>.from(json['metadata'] as Map)
            : const {},
      );
}
