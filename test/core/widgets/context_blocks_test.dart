import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/widgets/context_window_packer.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';

void main() {
  test('thinking takes no room, because it is not sent again', () {
    int history(String? thinking) => buildLiveContextBlocks(
          systemPrompt: 'Hello',
          messages: [
            ChatMessage(
              role: 'assistant',
              content: 'The train leaves at ten.',
              thinkingContent: thinking,
              timestamp: DateTime.utc(2026, 12, 23),
            ),
            ChatMessage(
              role: 'user',
              content: 'Thanks',
              timestamp: DateTime.utc(2026, 12, 23),
            ),
          ],
        ).singleWhere((block) => block.kind == ContextBlockKind.history).tokens;

    expect(history('Let me think about trains. ' * 50), history(null));
  });
}
