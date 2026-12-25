import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/prompt_composer.dart';

void main() {
  test('a long passage is shown from the part that fits the question', () {
    final filler = List.filled(12, 'The balcony faces south and is sunny.');
    final passage = [
      ...filler,
      'Garlic cloves are planted five centimetres deep in October.',
      ...filler,
    ].join(' ');
    final prompt = PromptComposer.buildListwiseRerankPrompt(
      query: 'How deep are garlic cloves planted?',
      passages: [passage, 'A short passage.'],
    );
    expect(prompt, contains('planted five centimetres deep'));
    expect(prompt, contains('[2] A short passage.\n'));
    expect(prompt.length, lessThan(600));
  });

  test('a long passage that shares no words is shown from its start', () {
    final prompt = PromptComposer.buildListwiseRerankPrompt(
      query: 'zebra',
      passages: ['First sentence. ${'More text here. ' * 60}'],
    );
    expect(prompt, contains('[1] First sentence.'));
  });
}
