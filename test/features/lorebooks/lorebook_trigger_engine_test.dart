import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/lorebooks/domain/lorebook.dart';
import 'package:pocketllm_lite/features/lorebooks/services/lorebook_trigger_engine.dart';

void main() {
  const engine = LorebookTriggerEngine();

  Lorebook makeBook(
    List<LorebookEntry> entries, {
    String id = 'book-1',
    bool enabled = true,
    int scanDepth = 2,
    int budgetPercent = 25,
    bool recursive = false,
  }) =>
      Lorebook(
        id: id,
        name: 'Test Book',
        enabled: enabled,
        entries: entries,
        scanDepth: scanDepth,
        budgetPercent: budgetPercent,
        recursive: recursive,
      );

  group('Key matching', () {
    test('comma-separated keys are case-insensitive by default', () {
      final book = makeBook([
        LorebookEntry(
          id: 'e1',
          keys: const ['dragon, wyrm'],
          content: 'Dragons hoard gold.',
        ),
      ]);
      final res = engine.evaluate(
        books: [book],
        recentMessages: const ['A huge WYRM flew overhead.'],
        contextWindowTokens: 4096,
      );
      expect(res.entries.map((e) => e.id), ['e1']);
      expect(res.totalTokens, greaterThan(0));
    });

    test('respects caseSensitive and matchWholeWords', () {
      final book = makeBook([
        LorebookEntry(
          id: 'case',
          keys: const ['Sol'],
          content: 'The star Sol.',
          caseSensitive: true,
        ),
        LorebookEntry(
          id: 'whole',
          keys: const ['cat'],
          content: 'A small feline.',
          matchWholeWords: true,
        ),
      ]);

      final miss = engine.evaluate(
        books: [book],
        recentMessages: const ['The solar catalog opened.'],
        contextWindowTokens: 4096,
      );
      expect(miss.entries, isEmpty);

      final hit = engine.evaluate(
        books: [book],
        recentMessages: const ['Sol warmed the sleeping cat!'],
        contextWindowTokens: 4096,
      );
      expect(hit.entries.map((e) => e.id).toSet(), {'case', 'whole'});
    });

    test('supports /pattern/flags regex keys and preserves commas in braces',
        () {
      expect(
        LorebookTriggerEngine.splitKeys('/a{1,3}/i, castle'),
        ['/a{1,3}/i', 'castle'],
      );
      expect(
        LorebookTriggerEngine.splitKeys('/foo/i, /bar/i'),
        ['/foo/i', '/bar/i'],
      );
      final book = makeBook([
        LorebookEntry(
          id: 're1',
          keys: const [r'/eld(er|ritch)\s+gate/i'],
          content: 'An ancient portal.',
        ),
      ]);
      final res = engine.evaluate(
        books: [book],
        recentMessages: const ['We approached the Eldritch Gate.'],
        contextWindowTokens: 4096,
      );
      expect(res.entries.map((e) => e.id), ['re1']);
    });
  });

  group('Untrusted regex safety', () {
    test(
        'rejects patterns over 200 chars, invalid syntax, and nested quantifiers',
        () {
      expect(
        LorebookTriggerEngine.isSafeRegexPattern('a' * 201),
        isFalse,
      );
      expect(LorebookTriggerEngine.isSafeRegexPattern('a' * 200), isTrue);
      expect(LorebookTriggerEngine.isSafeRegexPattern('(a+)+'), isFalse);
      expect(LorebookTriggerEngine.isSafeRegexPattern('(a*)*'), isFalse);
      expect(LorebookTriggerEngine.isSafeRegexPattern('(a+)*'), isFalse);
      expect(LorebookTriggerEngine.isSafeRegexPattern('([a-z]+)+'), isFalse);
      expect(LorebookTriggerEngine.isSafeRegexPattern('(a{1,5})+'), isFalse);
      expect(LorebookTriggerEngine.isSafeRegexPattern('(a|aa)+'), isFalse);
      expect(LorebookTriggerEngine.tryCompileSafeRegex('/[unclosed/'), isNull);

      final book = makeBook([
        LorebookEntry(
          id: 'evil',
          keys: const [r'/(a+)+$/', '/[broken/'],
          content: 'Should never fire.',
        ),
      ]);
      final res = engine.evaluate(
        books: [book],
        recentMessages: ['${'a' * 30}!'],
        contextWindowTokens: 4096,
      );
      expect(res.entries, isEmpty);
    });

    test('caps regex scanning to the most recent 4000 characters', () {
      final book = makeBook([
        LorebookEntry(
          id: 're-cap',
          keys: const ['/secretword/i'],
          content: 'Found secret.',
        ),
      ]);
      final oldText = 'secretword ${'x' * 4100}';
      final miss = engine.evaluate(
        books: [book],
        recentMessages: [oldText],
        contextWindowTokens: 4096,
      );
      expect(miss.entries, isEmpty);

      final recentText = '${'x' * 4100} secretword';
      final hit = engine.evaluate(
        books: [book],
        recentMessages: [recentText],
        contextWindowTokens: 4096,
      );
      expect(hit.entries.map((e) => e.id), ['re-cap']);
    });
  });

  group('Secondary keys & selectiveLogic', () {
    test('evaluates AND ANY, AND ALL, NOT ANY, and NOT ALL', () {
      final book = makeBook([
        LorebookEntry(
          id: 'and_any',
          keys: const ['sword'],
          secondaryKeys: const ['fire', 'ice'],
          selectiveLogic: LorebookSelectiveLogic.andAny,
          content: 'Elemental blade.',
        ),
        LorebookEntry(
          id: 'and_all',
          keys: const ['sword'],
          secondaryKeys: const ['fire', 'ice'],
          selectiveLogic: LorebookSelectiveLogic.andAll,
          content: 'Twin-element blade.',
        ),
        LorebookEntry(
          id: 'not_any',
          keys: const ['sword'],
          secondaryKeys: const ['fire', 'ice'],
          selectiveLogic: LorebookSelectiveLogic.notAny,
          content: 'Plain steel blade.',
        ),
        LorebookEntry(
          id: 'not_all',
          keys: const ['sword'],
          secondaryKeys: const ['fire', 'ice'],
          selectiveLogic: LorebookSelectiveLogic.notAll,
          content: 'Not both elements.',
        ),
      ]);

      final fireOnly = engine.evaluate(
        books: [book],
        recentMessages: const ['She drew a sword of fire.'],
        contextWindowTokens: 4096,
      );
      expect(
        fireOnly.entries.map((e) => e.id).toSet(),
        {'and_any', 'not_all'},
      );

      final both = engine.evaluate(
        books: [book],
        recentMessages: const ['A sword of fire and ice.'],
        contextWindowTokens: 4096,
      );
      expect(both.entries.map((e) => e.id).toSet(), {'and_any', 'and_all'});

      final neither = engine.evaluate(
        books: [book],
        recentMessages: const ['A simple iron sword.'],
        contextWindowTokens: 4096,
      );
      expect(neither.entries.map((e) => e.id).toSet(), {'not_any', 'not_all'});
    });
  });

  group('Constant, scan depth, order, budget, recursion, and titles', () {
    test('constant entries always trigger and titles are never emitted', () {
      final book = makeBook([
        LorebookEntry(
          id: 'const1',
          comment: 'SECRET_TITLE_DO_NOT_SEND',
          content: 'The world has two moons.',
          constant: true,
        ),
        LorebookEntry(
          id: 'disabled',
          content: 'Disabled lore.',
          constant: true,
          enabled: false,
        ),
      ]);
      final res = engine.evaluate(
        books: [book],
        recentMessages: const [],
        contextWindowTokens: 4096,
      );
      expect(res.entries.map((e) => e.id), ['const1']);
      expect(res.formattedContext, 'The world has two moons.');
      expect(res.formattedContext, isNot(contains('SECRET_TITLE_DO_NOT_SEND')));
    });

    test('scanDepth defaults to last 2 messages', () {
      final book = makeBook([
        LorebookEntry(
          id: 'e1',
          keys: const ['tavern'],
          content: 'The Green Dragon tavern.',
        ),
      ]);
      final miss = engine.evaluate(
        books: [book],
        recentMessages: const [
          'We left the tavern.',
          'The road was muddy.',
          'Night fell quickly.',
        ],
        contextWindowTokens: 4096,
      );
      expect(miss.entries, isEmpty);

      final deeper = engine.evaluate(
        books: [book.copyWith(scanDepth: 3)],
        recentMessages: const [
          'We left the tavern.',
          'The road was muddy.',
          'Night fell quickly.',
        ],
        contextWindowTokens: 4096,
      );
      expect(deeper.entries.map((e) => e.id), ['e1']);
    });

    test('budgets constants first then higher order, and orders higher later',
        () {
      final book = makeBook([
        LorebookEntry(
          id: 'const_low',
          content: 'CONST',
          constant: true,
          order: 10,
        ),
        LorebookEntry(
          id: 'low_order',
          keys: const ['city'],
          content: 'LOW_ORDER',
          order: 50,
        ),
        LorebookEntry(
          id: 'high_order',
          keys: const ['city'],
          content: 'HIGH_ORDER',
          order: 200,
        ),
      ]);

      // Exact token counter: each entry costs 10 tokens; budget = 20 tokens.
      // Constant (10) + high_order (10) fit; low_order is dropped.
      final res = engine.evaluate(
        books: [book],
        recentMessages: const ['Welcome to the city.'],
        contextWindowTokens: 80, // 25% of 80 = 20 tokens
        tokenCounter: (_) => 10,
      );
      expect(res.tokenBudget, 20);
      expect(res.totalTokens, 20);
      // Ascending order: const_low (10) then high_order (200) so higher wins.
      expect(res.entries.map((e) => e.id), ['const_low', 'high_order']);
      expect(res.formattedContext, 'CONST\n\nHIGH_ORDER');
    });

    test('recursion is off by default and capped at 2 steps when on', () {
      final entries = [
        LorebookEntry(
          id: 's0',
          keys: const ['alpha'],
          content: 'Mentions beta.',
          order: 1,
        ),
        LorebookEntry(
          id: 's1',
          keys: const ['beta'],
          content: 'Mentions gamma.',
          order: 2,
        ),
        LorebookEntry(
          id: 's2',
          keys: const ['gamma'],
          content: 'Mentions delta.',
          order: 3,
        ),
        LorebookEntry(
          id: 's3',
          keys: const ['delta'],
          content: 'Step 3 should not trigger.',
          order: 4,
        ),
      ];

      final off = engine.evaluate(
        books: [makeBook(entries, recursive: false)],
        recentMessages: const ['alpha'],
        contextWindowTokens: 4096,
      );
      expect(off.entries.map((e) => e.id), ['s0']);

      final on = engine.evaluate(
        books: [makeBook(entries, recursive: true)],
        recentMessages: const ['alpha'],
        contextWindowTokens: 4096,
      );
      expect(on.entries.map((e) => e.id), ['s0', 's1', 's2']);
    });

    test('resolveActiveLorebooks combines persona links and per-chat overrides',
        () {
      final b1 = makeBook(const [], id: 'b1');
      final b2 = makeBook(const [], id: 'b2');
      final b3 = makeBook(const [], id: 'b3', enabled: false);

      final active = resolveActiveLorebooks(
        allBooks: [b1, b2, b3],
        personaBookIds: const ['b1', 'b2'],
        chatOverrides: const {'b2': false, 'b3': true},
      );
      expect(active.map((b) => b.id).toSet(), {'b1', 'b3'});
      expect(active.every((b) => b.enabled), isTrue);
    });
  });
}
