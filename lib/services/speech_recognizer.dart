import 'dart:io';
import 'dart:typed_data';

import 'package:llamadart/llamadart.dart' as llama;
import 'package:path/path.dart' as p;

import '../features/media/domain/speech_models.dart';
import 'speech_segmenter.dart';

/// Turns one piece of speech into text. Used for one job, then thrown away.
abstract interface class SpeechRecognizer {
  /// Empty when there are no words in [samples].
  Future<String> recognize(Int16List samples);
  Future<void> dispose();
}

typedef SpeechRecognizerLoader = Future<SpeechRecognizer> Function(
  SpeechModel model,
  Directory folder,
  String language,
);

Future<SpeechRecognizer> loadSpeechRecognizer(
  SpeechModel model,
  Directory folder,
  String language,
) async {
  String file(int index) => p.join(folder.path, model.files[index].name);
  switch (model.runtime) {
    case SpeechRuntime.liteRt:
      return _LlamadartRecognizer(
        await llama.SpeechToTextEngine.load(
          llama.SpeechToTextModel(
            llama.ModelSource.path(file(0)),
            tokenizer: llama.ModelSource.path(file(1)),
            adapter: const llama.LiteRtLmAsrAdapter(
              llama.LiteRtLmAsrModelPreset.whisperTiny,
            ),
          ),
        ),
        (samples) => llama.SpeechAudioPcmInput(
          Float32List.fromList([for (final value in samples) value / 32768]),
        ),
      );
    case SpeechRuntime.llamaCpp:
      return _LlamadartRecognizer(
        await llama.SpeechToTextEngine.load(
          llama.SpeechToTextModel(
            llama.ModelSource.path(file(0)),
            projector: llama.ModelSource.path(file(1)),
            adapter: const llama.Qwen3AsrAdapter(),
          ),
          params: const llama.LlamaCppModelParams(
            contextSize: 2048,
            maxParallelSequences: 1,
          ),
        ),
        (samples) => llama.SpeechAudioBytesInput(speechWavBytes(samples)),
      );
  }
}

class _LlamadartRecognizer implements SpeechRecognizer {
  _LlamadartRecognizer(this._engine, this._input);

  final llama.SpeechToTextEngine _engine;
  final llama.SpeechAudioInput Function(Int16List samples) _input;

  @override
  Future<String> recognize(Int16List samples) async {
    try {
      final result = await _engine.transcribeOnce(
        llama.SpeechToTextRequest(audio: _input(samples), maxOutputTokens: 400),
      );
      return result.text;
    } on llama.LlamaSpeechTranscriptTruncatedException catch (error) {
      // A piece of 15 seconds never needs that many words: it is a loop.
      return error.partialTranscript;
    } on llama.LlamaSpeechException catch (error) {
      if (error.message.contains('empty transcript')) return '';
      rethrow;
    }
  }

  @override
  Future<void> dispose() => _engine.dispose();
}
