import '../../model_browser/domain/model_store_model.dart';

enum SpeechRuntime { liteRt, llamaCpp, cactus }

/// One file of a speech model, pinned to a commit.
class SpeechModelFile {
  const SpeechModelFile({
    required this.repo,
    required this.commit,
    required this.name,
    required this.sizeBytes,
    required this.sha256,
  });

  final String repo;
  final String commit;
  final String name;
  final int sizeBytes;
  final String sha256;

  String get url => 'https://huggingface.co/$repo/resolve/$commit/$name';
}

class SpeechModel {
  const SpeechModel({
    required this.id,
    required this.name,
    required this.runtime,
    this.files = const [],
    this.languages,
    this.license,
  });

  final String id;
  final String name;
  final SpeechRuntime runtime;

  /// The model first, then its projector or tokenizer. Empty for the old
  /// Cactus model, which is not offered any more.
  final List<SpeechModelFile> files;

  /// Null when the model finds the language itself.
  final Set<String>? languages;
  final String? license;

  bool get isOffered => files.isNotEmpty;
  int get sizeBytes => files.fold(0, (sum, file) => sum + file.sizeBytes);
  int get sizeMb => (sizeBytes / (1024 * 1024)).round();

  /// Without a choice of language, an English-only model hears English.
  bool understands(String language) =>
      languages == null || language == 'auto' || languages!.contains(language);

  ModelStoreModel? toStoreModel() => !isOffered
      ? null
      : ModelStoreModel(
          id: id,
          name: name,
          runtime: ModelStoreRuntime.speech,
          sizeMb: sizeMb,
          downloadUrl: files.first.url,
          archiveFilename: files.first.name,
          quantizationBits: 8,
          capabilities: const {'Speech to text'},
          source: 'Hugging Face',
          license: license,
          licenseUrl: 'https://huggingface.co/${files.first.repo}',
          sha256: files.first.sha256,
          sizeBytes: sizeBytes,
          liteEligible: sizeMb < 100,
        );
}

const speechModels = <SpeechModel>[
  SpeechModel(
    id: 'whisper-tiny-en',
    name: 'Whisper Tiny (English)',
    runtime: SpeechRuntime.liteRt,
    languages: {'en'},
    license: 'Apache-2.0',
    files: [
      SpeechModelFile(
        repo: 'litert-community/whisper-tiny',
        commit: '9d0bc311c487b282cd37dc846a0a75624e0bcd74',
        name: 'whisper_tiny_30s_i8.litertlm',
        sizeBytes: 41804416,
        sha256:
            '92f194600d98e1d94b1ff6f636d109c0f4ac66f3f6a1803f7a665e93daf78012',
      ),
      SpeechModelFile(
        repo: 'openai/whisper-tiny',
        commit: '169d4a4341b33bc18d8881c4b69c2e104e1cc0af',
        name: 'tokenizer.json',
        sizeBytes: 2480466,
        sha256:
            '27fc476bfe7f17299480be2273fc0608e4d5a99aba2ab5dec5374b4482d1a566',
      ),
    ],
  ),
  SpeechModel(
    id: 'qwen3-asr-0.6b',
    name: 'Qwen3-ASR 0.6B',
    runtime: SpeechRuntime.llamaCpp,
    license: 'Apache-2.0',
    files: [
      SpeechModelFile(
        repo: 'ggml-org/Qwen3-ASR-0.6B-GGUF',
        commit: 'b98bf4381df3b400b929dcaff0dc83b6dafe221b',
        name: 'Qwen3-ASR-0.6B-Q8_0.gguf',
        sizeBytes: 804749536,
        sha256:
            '05c9e10cecb37f6fc0cac0e786195dba82f12c15021f0b8a09473dbf3b6f090d',
      ),
      SpeechModelFile(
        repo: 'ggml-org/Qwen3-ASR-0.6B-GGUF',
        commit: 'b98bf4381df3b400b929dcaff0dc83b6dafe221b',
        name: 'mmproj-Qwen3-ASR-0.6B-Q8_0.gguf',
        sizeBytes: 214392544,
        sha256:
            '3b5e371a03e7d14bc1b5a66f38ff3c5eec3a99b3f96deb72b3814da9adafb16d',
      ),
    ],
  ),
  SpeechModel(
    id: 'whisper-tiny',
    name: 'Whisper Tiny (older)',
    runtime: SpeechRuntime.cactus,
  ),
];

SpeechModel? speechModelById(String? id) =>
    speechModels.where((model) => model.id == id).firstOrNull;

/// The model that recognizes [language], or null when none of the [installed]
/// ones can. A [chosen] model wins as long as it understands the language.
SpeechModel? pickSpeechModel({
  required Set<String> installed,
  required String language,
  String? chosen,
}) {
  final usable = speechModels.where(
    (model) => installed.contains(model.id) && model.understands(language),
  );
  return usable.where((model) => model.id == chosen).firstOrNull ??
      usable.firstOrNull;
}

/// What to download when nothing installed understands [language].
SpeechModel suggestedSpeechModel(String language, {bool liteRt = true}) =>
    speechModels.firstWhere(
      (model) =>
          model.isOffered &&
          model.understands(language) &&
          (liteRt || model.runtime != SpeechRuntime.liteRt),
    );
