enum RagRetrievalMode {
  keyword,
  semantic,
  hybrid;

  String get label => switch (this) {
        keyword => 'Keyword',
        semantic => 'Semantic',
        hybrid => 'Hybrid',
      };

  String get description => switch (this) {
        keyword => 'Fast BM25 search. No embedding model required.',
        semantic =>
          'Meaning-based cosine search using a local embedding model.',
        hybrid => 'Combines keyword and semantic scores for stronger recall.',
      };

  bool get requiresEmbedding => this != keyword;

  static RagRetrievalMode parse(String? value) => values.firstWhere(
        (mode) => mode.name == value,
        orElse: () => RagRetrievalMode.keyword,
      );
}

class EmbeddingModelOption {
  final String id;
  final String name;
  final int catalogSizeMb;
  final String summary;

  const EmbeddingModelOption({
    required this.id,
    required this.name,
    required this.catalogSizeMb,
    required this.summary,
  });
}

const supportedEmbeddingModels = <EmbeddingModelOption>[
  EmbeddingModelOption(
    id: 'qwen3-0.6-embed',
    name: 'Qwen3 Embedding 0.6B',
    catalogSizeMb: 394,
    summary: 'Multilingual embedding model from the Cactus catalog.',
  ),
  EmbeddingModelOption(
    id: 'nomic2-embed-300m',
    name: 'Nomic Embed Text v2 MoE',
    catalogSizeMb: 533,
    summary: 'Multilingual retrieval model from the Cactus catalog.',
  ),
];

class RagSetupStatus {
  final RagRetrievalMode mode;
  final String? embeddingModelId;
  final bool embeddingModelInstalled;

  const RagSetupStatus({
    required this.mode,
    required this.embeddingModelId,
    required this.embeddingModelInstalled,
  });

  bool get ready => !mode.requiresEmbedding || embeddingModelInstalled;
}

/// Which local sources document search includes.
enum RagSourceFilter {
  documents,
  memories,
  both;

  String get label => switch (this) {
        documents => 'Documents',
        memories => 'Memories',
        both => 'Both',
      };

  bool get includesDocuments => this != memories;
  bool get includesMemories => this != documents;

  Set<String> get sourceTypes => switch (this) {
        documents => const {'document'},
        memories => const {'memory'},
        both => const {'document', 'memory'},
      };

  static RagSourceFilter parse(String? value) => values.firstWhere(
        (filter) => filter.name == value,
        orElse: () => RagSourceFilter.documents,
      );
}

/// User-configurable search quality options. All model-assisted stages default
/// OFF so retrieval stays byte-identical until explicitly enabled.
class RagSearchOptions {
  final bool queryRewriteEnabled;
  final bool hydeEnabled;
  final bool rerankingEnabled;
  final RagSourceFilter sourceFilter;

  const RagSearchOptions({
    this.queryRewriteEnabled = false,
    this.hydeEnabled = false,
    this.rerankingEnabled = false,
    this.sourceFilter = RagSourceFilter.documents,
  });

  RagSearchOptions copyWith({
    bool? queryRewriteEnabled,
    bool? hydeEnabled,
    bool? rerankingEnabled,
    RagSourceFilter? sourceFilter,
  }) =>
      RagSearchOptions(
        queryRewriteEnabled: queryRewriteEnabled ?? this.queryRewriteEnabled,
        hydeEnabled: hydeEnabled ?? this.hydeEnabled,
        rerankingEnabled: rerankingEnabled ?? this.rerankingEnabled,
        sourceFilter: sourceFilter ?? this.sourceFilter,
      );

  @override
  bool operator ==(Object other) =>
      other is RagSearchOptions &&
      other.queryRewriteEnabled == queryRewriteEnabled &&
      other.hydeEnabled == hydeEnabled &&
      other.rerankingEnabled == rerankingEnabled &&
      other.sourceFilter == sourceFilter;

  @override
  int get hashCode => Object.hash(
        queryRewriteEnabled,
        hydeEnabled,
        rerankingEnabled,
        sourceFilter,
      );
}

class RagReindexSummary {
  final int reindexedCount;
  final int skippedCount;
  final int failedCount;

  const RagReindexSummary({
    required this.reindexedCount,
    required this.skippedCount,
    this.failedCount = 0,
  });
}
