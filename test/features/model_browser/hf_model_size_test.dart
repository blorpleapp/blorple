import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/model_browser/domain/hf_model.dart';

void main() {
  int? size(String name, Map<String, Object?>? gguf) =>
      HFModel.fromJson({'id': 'org/$name', 'gguf': gguf}).sizeBytes;

  test('counts parameters, not bytes', () {
    // Llama 3.1 8B: 8.03 billion parameters, 16 GB at F16.
    final bytes = size('Llama-3.1-8B-GGUF', {
      'total': 8030261312,
      'totalFileSize': 16068891200,
    });
    expect(bytes! / 1e9, closeTo(5.2, 0.1));
  });

  test('uses the file size when it is smaller', () {
    expect(
      size(
          'tiny-1B-Q2-GGUF', {'total': 1000000000, 'totalFileSize': 400000000}),
      400000000,
    );
  });

  test('stays unknown when the metadata describes a helper file', () {
    expect(
      size('Qwen4-35B-A3B-Uncensored-GGUF', {
        'total': 26817024,
        'totalFileSize': 30000000,
      }),
      isNull,
    );
  });

  test('stays unknown without GGUF metadata', () {
    expect(size('some-model', null), isNull);
  });
}
