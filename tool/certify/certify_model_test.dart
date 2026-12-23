// Runs the certification checks on this computer against a real GGUF file.
//
//   MODEL_FILE=path/to/model.gguf flutter test tool/certify/certify_model_test.dart
//
// On Windows and Linux, LLAMADART_NATIVE_LIB_DIR has to name the folder with
// the native libraries (build/native_assets/<os> after a build). Speed on a
// computer says nothing about a phone; the checks do. One JSON line per model
// goes to the file in REPORT_FILE, for tool/certify/report.py.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';

import 'model_checks.dart';

void main() {
  final path = Platform.environment['MODEL_FILE'] ?? '';
  final report = Platform.environment['REPORT_FILE'] ?? '';

  test(
    'certify ${p.basename(path)}',
    () async {
      final source = File(path);
      final id = p.basenameWithoutExtension(path);
      final root = Directory.systemTemp.createTempSync('certify');
      final folder = Directory(p.join(root.path, id))..createSync();
      // A hard link costs no disk space; a copy is the fallback.
      final target = File(p.join(folder.path, p.basename(path)));
      final linked = Platform.isWindows
          ? Process.runSync(
              'cmd',
              ['/c', 'mklink', '/H', target.path, source.absolute.path],
            ).exitCode
          : Process.runSync('ln', [source.absolute.path, target.path]).exitCode;
      if (linked != 0) source.copySync(target.path);

      final service = LlamaCppInferenceService(
        contextSize: 2048,
        modelsDirectory: () async => root,
      );
      try {
        final result = await ModelCertifier(service, id).run(target);
        result['device'] = Platform.operatingSystem;
        if (report.isNotEmpty) {
          File(report).writeAsStringSync(
            '${jsonEncode(result)}\n',
            mode: FileMode.append,
          );
        }
        // ignore: avoid_print
        print('CERT ${jsonEncode(result)}');
        expect(result['certified'], isTrue);
      } finally {
        await service.unloadAll();
        try {
          root.deleteSync(recursive: true);
        } on FileSystemException {
          // Windows can hold the file a moment longer; it is only a link.
        }
      }
    },
    skip: path.isEmpty ? 'Set MODEL_FILE to a GGUF file.' : false,
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
