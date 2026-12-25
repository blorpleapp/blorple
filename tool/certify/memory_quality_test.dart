// Shows which facts a real chat model saves with "Remember facts from chats".
//
//   MODEL_FILE=path/to/model.gguf flutter test tool/certify/memory_quality_test.dart
//
// The setup is the same as for certify_model_test.dart.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/local_memory_service.dart';

/// A message, and a word each saved fact must be about.
const _messages = <String, List<String>>{
  'I am a baker and I prefer short answers': ['baker', 'short'],
  'My sister Clara lives in Oslo.': ['clara'],
  'Hi! I am learning Portuguese for a trip to Porto. Any tips?': ['portuguese'],
  'I live in Trier and I have two cats': ['trier', 'cats'],
  'Always answer in metric units, please.': ['metric'],
  'What is my boat called': [],
  'Write a poem about the sea': [],
  'Translate good morning to French': [],
  'Thanks, that helped!': [],
  'Which bin holds the PTFE Thread Tape': [],
};

void main() {
  final path = Platform.environment['MODEL_FILE'] ?? '';

  test(
    'memories saved by ${p.basename(path)}',
    () async {
      final id = p.basenameWithoutExtension(path);
      final root = Directory.systemTemp.createTempSync('memory_quality');
      final folder = Directory(p.join(root.path, 'models', id))
        ..createSync(recursive: true);
      final target = p.join(folder.path, p.basename(path));
      final linked = Platform.isWindows
          ? Process.runSync('cmd', [
              '/c',
              'mklink',
              '/H',
              target,
              File(path).absolute.path,
            ]).exitCode
          : Process.runSync('ln', [File(path).absolute.path, target]).exitCode;
      if (linked != 0) File(path).copySync(target);
      final model = LlamaCppInferenceService(
        contextSize: 4096,
        modelsDirectory: () async => folder.parent,
      );

      final memory = LocalMemoryService();
      var expected = 0;
      var found = 0;
      var wrong = 0;
      for (final entry in _messages.entries) {
        for (final saved in memory.getMemories(includeSuperseded: true)) {
          await memory.deleteMemory(saved.id);
        }
        final pipeline = GenerationPipeline(
          resolveInference: (_) async => model,
          memoryService: memory,
        );
        await pipeline.complete(
          ChatRequest(
            modelId: id,
            maxTokens: 8,
            enableThinking: false,
            messages: [ChatRequestMessage(role: 'user', content: entry.key)],
          ),
          options: const GenerationOptions(
            enableMemoryExtraction: true,
            onDevice: true,
          ),
        );
        // ignore: invalid_use_of_visible_for_testing_member
        await pipeline.waitForBackgroundCompaction();
        final facts = memory.getMemories().map((m) => m.fact).toList();
        expected += entry.value.length;
        for (final word in entry.value) {
          if (facts.any((fact) => fact.toLowerCase().contains(word))) found++;
        }
        wrong += facts
            .where(
              (fact) => !entry.value.any(fact.toLowerCase().contains),
            )
            .length;
        // ignore: avoid_print
        print('${entry.key} -> $facts');
      }
      // ignore: avoid_print
      print('$id: $found of $expected facts, $wrong wrong');
      await model.unloadAll();
      root.deleteSync(recursive: true);
    },
    skip: path.isEmpty ? 'set MODEL_FILE' : false,
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
