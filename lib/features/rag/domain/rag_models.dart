import '../../model_browser/domain/model_store_model.dart';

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

enum EmbeddingModelRuntime {
  llamaCpp,
  cactus,
}

class EmbeddingModelOption {
  final String id;
  final String name;
  final int catalogSizeMb;
  final String summary;
  final EmbeddingModelRuntime runtime;
  final String? repo;
  final String? commit;
  final String? filename;
  final int? sizeBytes;
  final String? sha256;
  final String? license;
  final String? languages;
  final int? dimension;
  final int? maxTokens;
  final String queryPrefix;
  final String documentPrefix;
  final bool offeredForNewDownloads;

  const EmbeddingModelOption({
    required this.id,
    required this.name,
    required this.catalogSizeMb,
    required this.summary,
    this.runtime = EmbeddingModelRuntime.llamaCpp,
    this.repo,
    this.commit,
    this.filename,
    this.sizeBytes,
    this.sha256,
    this.license,
    this.languages,
    this.dimension,
    this.maxTokens,
    this.queryPrefix = '',
    this.documentPrefix = '',
    this.offeredForNewDownloads = true,
  });

  bool get isGguf => runtime == EmbeddingModelRuntime.llamaCpp;

  String? get downloadUrl {
    if (repo == null || commit == null || filename == null) return null;
    return 'https://huggingface.co/$repo/resolve/$commit/$filename';
  }

  String? get repoUrl => repo == null ? null : 'https://huggingface.co/$repo';

  ModelStoreModel? toStoreModel() {
    final url = downloadUrl;
    final file = filename;
    if (!isGguf || url == null || file == null) return null;
    return ModelStoreModel(
      id: id,
      name: name,
      runtime: ModelStoreRuntime.onDevice,
      sizeMb: catalogSizeMb,
      downloadUrl: url,
      archiveFilename: file,
      quantizationBits: 8,
      capabilities: const {'Embeddings'},
      source: 'Hugging Face · llama.cpp',
      license: license,
      licenseUrl: repoUrl,
      isGguf: true,
      sha256: sha256,
      description: summary,
      sizeBytes: sizeBytes,
      // All of them are far smaller than the chat models Lite mode offers.
      liteEligible: true,
    );
  }
}

/// Default embedding model for a new knowledge base.
const String defaultEmbeddingModelId = 'bge-small-en-v1.5-q8_0';

/// Hand-checked embedding models. The llama.cpp GGUF models come first and are
/// offered for download; legacy Cactus bundles stay last and remain usable for
/// devices that already have them installed.
const supportedEmbeddingModels = <EmbeddingModelOption>[
  EmbeddingModelOption(
    id: 'bge-small-en-v1.5-q8_0',
    name: 'BGE Small EN v1.5',
    catalogSizeMb: 36,
    summary: 'Small, fast English embeddings (384d, 512 tokens).',
    runtime: EmbeddingModelRuntime.llamaCpp,
    repo: 'CompendiumLabs/bge-small-en-v1.5-gguf',
    commit: 'd32f8c040ea3b516330eeb75b72bcc2d3a780ab7',
    filename: 'bge-small-en-v1.5-q8_0.gguf',
    sizeBytes: 36806944,
    sha256: 'ec38e8da142596baa913124ae50550de284b6916bf59577ef2f0cb9660c2f514',
    license: 'MIT',
    languages: 'English',
    dimension: 384,
    maxTokens: 512,
    queryPrefix: 'Represent this sentence for searching relevant passages: ',
    documentPrefix: '',
    offeredForNewDownloads: true,
  ),
  EmbeddingModelOption(
    id: 'nomic-embed-text-v1.5.q8_0',
    name: 'Nomic Embed Text v1.5',
    catalogSizeMb: 140,
    summary: 'Higher-capacity English embeddings (768d, 2048 tokens).',
    runtime: EmbeddingModelRuntime.llamaCpp,
    repo: 'nomic-ai/nomic-embed-text-v1.5-GGUF',
    commit: '0188c9bf409793f810680a5a431e7b899c46104c',
    filename: 'nomic-embed-text-v1.5.Q8_0.gguf',
    sizeBytes: 146146432,
    sha256: '3e24342164b3d94991ba9692fdc0dd08e3fd7362e0aacc396a9a5c54a544c3b7',
    license: 'Apache-2.0',
    languages: 'English',
    dimension: 768,
    maxTokens: 2048,
    queryPrefix: 'search_query: ',
    documentPrefix: 'search_document: ',
    offeredForNewDownloads: true,
  ),
  EmbeddingModelOption(
    id: 'embeddinggemma-300m-q8_0',
    name: 'EmbeddingGemma 300M',
    catalogSizeMb: 319,
    summary: 'Multilingual embeddings (768d, 2048 tokens).',
    runtime: EmbeddingModelRuntime.llamaCpp,
    repo: 'ggml-org/embeddinggemma-300M-GGUF',
    commit: '0f741b5a6585bd53aeb15cd1372c56f2a0f65e12',
    filename: 'embeddinggemma-300M-Q8_0.gguf',
    sizeBytes: 333590944,
    sha256: 'b5ce9d77a3fc4b3b39ccb5643c36777911cc4eb46a66962eadfa3f5f60490d63',
    license: 'Gemma Terms of Use',
    languages: 'Multilingual',
    dimension: 768,
    maxTokens: 2048,
    queryPrefix: 'task: search result | query: ',
    documentPrefix: 'title: none | text: ',
    offeredForNewDownloads: true,
  ),
  EmbeddingModelOption(
    id: 'qwen3-0.6-embed',
    name: 'Qwen3 Embedding 0.6B',
    catalogSizeMb: 394,
    summary: 'Legacy Cactus multilingual embedding bundle.',
    runtime: EmbeddingModelRuntime.cactus,
    offeredForNewDownloads: false,
  ),
  EmbeddingModelOption(
    id: 'nomic2-embed-300m',
    name: 'Nomic Embed Text v2 MoE',
    catalogSizeMb: 533,
    summary: 'Legacy Cactus multilingual embedding bundle.',
    runtime: EmbeddingModelRuntime.cactus,
    offeredForNewDownloads: false,
  ),
];

EmbeddingModelOption? embeddingModelById(String? id) {
  if (id == null || id.trim().isEmpty) return null;
  final lower = id.trim().toLowerCase();
  for (final model in supportedEmbeddingModels) {
    if (model.id == id || model.id.toLowerCase() == lower) return model;
  }
  return null;
}

EmbeddingModelOption? embeddingModelByFilename(String filename) {
  final lower = filename.trim().toLowerCase();
  for (final model in supportedEmbeddingModels) {
    if (model.filename?.toLowerCase() == lower) return model;
  }
  return null;
}

bool isKnownEmbeddingModelId(String? id) => embeddingModelById(id) != null;

List<ModelStoreModel> ggufEmbeddingStoreModels() => [
      for (final model in supportedEmbeddingModels)
        if (model.offeredForNewDownloads && model.isGguf)
          if (model.toStoreModel() case final storeModel?) storeModel,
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
  final bool connectionsEnabled;
  final RagSourceFilter sourceFilter;

  const RagSearchOptions({
    this.queryRewriteEnabled = false,
    this.hydeEnabled = false,
    this.rerankingEnabled = false,
    this.connectionsEnabled = false,
    this.sourceFilter = RagSourceFilter.documents,
  });

  RagSearchOptions copyWith({
    bool? queryRewriteEnabled,
    bool? hydeEnabled,
    bool? rerankingEnabled,
    bool? connectionsEnabled,
    RagSourceFilter? sourceFilter,
  }) =>
      RagSearchOptions(
        queryRewriteEnabled: queryRewriteEnabled ?? this.queryRewriteEnabled,
        hydeEnabled: hydeEnabled ?? this.hydeEnabled,
        rerankingEnabled: rerankingEnabled ?? this.rerankingEnabled,
        connectionsEnabled: connectionsEnabled ?? this.connectionsEnabled,
        sourceFilter: sourceFilter ?? this.sourceFilter,
      );

  @override
  bool operator ==(Object other) =>
      other is RagSearchOptions &&
      other.queryRewriteEnabled == queryRewriteEnabled &&
      other.hydeEnabled == hydeEnabled &&
      other.rerankingEnabled == rerankingEnabled &&
      other.connectionsEnabled == connectionsEnabled &&
      other.sourceFilter == sourceFilter;

  @override
  int get hashCode => Object.hash(
        queryRewriteEnabled,
        hydeEnabled,
        rerankingEnabled,
        connectionsEnabled,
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
