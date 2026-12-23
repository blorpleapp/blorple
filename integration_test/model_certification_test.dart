import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';

import '../tool/certify/model_checks.dart';

/// The certification checks on a real phone. Prints one `CERT {json}` line for
/// tool/certify/report.py.
///
///   adb push model.gguf /data/local/tmp/certify.gguf
///   flutter test integration_test/model_certification_test.dart -d DEVICE \
///     --dart-define=MODEL_NAME=Qwen3-0.6B-Q4_K_M \
///     --dart-define=DEVICE_NAME="Pixel 10"
const _source = '/data/local/tmp/certify.gguf';
const _name = String.fromEnvironment('MODEL_NAME', defaultValue: 'model');
const _device = String.fromEnvironment('DEVICE_NAME', defaultValue: 'phone');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('certify a model', (tester) async {
    final source = File(_source);
    expect(await source.exists(), isTrue, reason: 'push a GGUF to $_source');

    // A folder of its own, so installed models stay as they are.
    final cache = await getTemporaryDirectory();
    final root = Directory(p.join(cache.path, 'certify'));
    if (root.existsSync()) root.deleteSync(recursive: true);
    final folder = Directory(p.join(root.path, _name))
      ..createSync(recursive: true);
    final target = await source.copy(p.join(folder.path, '$_name.gguf'));

    final service = LlamaCppInferenceService(
      contextSize: 2048,
      modelsDirectory: () async => root,
    );
    try {
      final result = await ModelCertifier(service, _name).run(target);
      result['device'] = _device;
      // ignore: avoid_print
      print('CERT ${jsonEncode(result)}');
      expect(result['certified'], isTrue);
    } finally {
      await service.unloadAll();
      root.deleteSync(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
