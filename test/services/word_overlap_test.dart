import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/hybrid_retrieval_service.dart';
import 'package:pocketllm_lite/services/local_memory_service.dart';
import 'package:pocketllm_lite/services/word_overlap.dart';

void main() {
  test('questions hold nothing to remember', () {
    expect(WordOverlap.statements('What is my boat called'), isEmpty);
    expect(WordOverlap.statements('Mein Boot heißt wie?'), isEmpty);
    expect(
      WordOverlap.statements('I am a baker. Can you help me? I live in Rome.'),
      'I am a baker. I live in Rome.',
    );
  });

  test('requests hold nothing to remember', () {
    expect(WordOverlap.statements('Write a poem about the sea'), isEmpty);
    expect(
      WordOverlap.statements('Now write a packing list with a reason for each'),
      isEmpty,
    );
    expect(WordOverlap.statements('Thanks Which hotel is it again'), isEmpty);
    for (final kept in [
      'Make a plan for my trip to Porto',
      'Always write in German',
      'Keep answers short',
      'Plants are my hobby',
    ]) {
      expect(WordOverlap.statements(kept), kept);
    }
  });

  test('a fact must come from the message', () {
    const message = 'I am a baker and I prefer short answers';
    expect(WordOverlap.isGrounded('The user is a baker', message), isTrue);
    expect(WordOverlap.isGrounded('User prefers short answers', message), true);
    expect(WordOverlap.isGrounded("My boat is named 'Husky'", message), false);
    expect(WordOverlap.isGrounded('The user', message), isFalse);
    expect(WordOverlap.isGrounded('I own a boar', 'I own a boat'), isFalse);
    expect(WordOverlap.isGrounded('我是面包师', '你好，我是面包师'), isTrue);
    expect(WordOverlap.isGrounded('我住在巴黎', '你好，我是面包师'), isFalse);
  });

  group('memories for an on-device model', () {
    UserMemoryEntry entry(String id, MemoryType type, String fact) =>
        UserMemoryEntry(
          id: id,
          type: type,
          subject: 'user',
          fact: fact,
          confidence: 0.9,
          createdAt: DateTime.now(),
          embedding: const [1, 0],
        );
    final memories = [
      entry('boat', MemoryType.personalFact, 'My boat is called Marigold'),
      entry('short', MemoryType.preference, 'I prefer short answers'),
    ];
    Set<String> ids(String query, {double? minimum, bool filter = true}) =>
        HybridRetrievalService()
            .retrieveMemories(
              userQuery: query,
              candidateMemories: memories,
              queryEmbedding: const [0.9, 0.1],
              minimumSimilarity: minimum,
              onlyRelevant: filter,
            )
            .map((result) => result.memory.id)
            .toSet();

    test('an unrelated fact stays out, a preference stays in', () {
      expect(ids('I am a baker'), {'short'});
      expect(ids('What is my boat called'), {'boat', 'short'});
    });

    test('a question about everything gets everything', () {
      expect(ids('What do you know about me?'), {'boat', 'short'});
    });

    test('an embedding model can find a fact in other words', () {
      expect(ids('Name of the yacht', minimum: 0.6), {'boat', 'short'});
      expect(ids('Name of the yacht'), {'short'});
    });

    test('other models get every memory', () {
      expect(ids('I am a baker', filter: false), {'boat', 'short'});
    });
  });
}
