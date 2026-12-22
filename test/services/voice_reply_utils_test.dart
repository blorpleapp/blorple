import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/voice_reply_utils.dart';

void main() {
  group('androidFlutterTtsRate', () {
    test('maps 1.0x to 0.5 and bounds 0.5x..2.0x to 0.25..1.0', () {
      expect(androidFlutterTtsRate(1.0), closeTo(0.5, 1e-9));
      expect(androidFlutterTtsRate(0.5), closeTo(0.25, 1e-9));
      expect(androidFlutterTtsRate(2.0), closeTo(1.0, 1e-9));
      expect(androidFlutterTtsRate(1.5), closeTo(0.75, 1e-9));
    });

    test('clamps out-of-range and non-finite speeds safely', () {
      expect(androidFlutterTtsRate(0.1), closeTo(0.25, 1e-9));
      expect(androidFlutterTtsRate(4.0), closeTo(1.0, 1e-9));
      expect(androidFlutterTtsRate(double.nan), closeTo(0.5, 1e-9));
      expect(androidFlutterTtsRate(double.infinity), closeTo(0.5, 1e-9));
    });
  });

  group('detectLanguageFromScript', () {
    test('detects Hangul, Kana, Han, and Devanagari', () {
      expect(detectLanguageFromScript('안녕하세요 반갑습니다.'), 'ko');
      expect(detectLanguageFromScript('こんにちは、世界！'), 'ja');
      expect(detectLanguageFromScript('カタカナのテスト'), 'ja');
      expect(detectLanguageFromScript('你好，世界。'), 'zh');
      expect(detectLanguageFromScript('नमस्ते दुनिया।'), 'hi');
    });

    test('returns null for Latin text and empty strings (engine default)', () {
      expect(detectLanguageFromScript('Hello world.'), isNull);
      expect(detectLanguageFromScript('Hola, ¿cómo estás?'), isNull);
      expect(detectLanguageFromScript('12345'), isNull);
      expect(detectLanguageFromScript('   '), isNull);
    });
  });

  group('cleanTextForSpeech', () {
    test('skips fenced code blocks, tables, images, raw URLs, and citations',
        () {
      const markdown = '''
## Summary

Here is a **well-known** [Blorple guide](https://example.com/guide) [1, 2].
![Diagram](https://example.com/img.png)
Visit https://example.com/raw for more.

```dart
void main() {
  print("Should not be spoken.");
}
```

| Model | Speed |
| --- | ---: |
| Qwen3 | 12 tok/s |

- First list item [Source 1]
1. Second state-of-the-art item
''';
      final cleaned = cleanTextForSpeech(markdown);
      expect(cleaned, contains('Summary'));
      expect(cleaned, contains('well-known'));
      expect(cleaned, contains('Blorple guide'));
      expect(cleaned, contains('First list item'));
      expect(cleaned, contains('Second state-of-the-art item'));
      expect(cleaned, isNot(contains('Should not be spoken')));
      expect(cleaned, isNot(contains('Qwen3')));
      expect(cleaned, isNot(contains('Diagram')));
      expect(cleaned, isNot(contains('https://')));
      expect(cleaned, isNot(contains('[1')));
      expect(cleaned, isNot(contains('Source 1')));
      expect(cleaned, isNot(contains('##')));
      expect(cleaned, isNot(contains('**')));
    });

    test('preserves hyphens inside words and apostrophes', () {
      final cleaned = cleanTextForSpeech(
        "It's a well-known, up-to-date co-op feature.",
      );
      expect(cleaned, "It's a well-known, up-to-date co-op feature.");
    });

    test('reads link text without URL and strips bare URLs cleanly', () {
      expect(
        cleanTextForSpeech('See [the docs](https://blorple.app/docs) now.'),
        'See the docs now.',
      );
      expect(
        cleanTextForSpeech('https://blorple.app/only-url'),
        isEmpty,
      );
    });
  });

  group('SentenceSplitter', () {
    test('does not split on abbreviations', () {
      final sentences = SentenceSplitter.splitAll(
        'Dr. Smith met Mrs. Jones at 3 p.m. today. They talked about e.g. tea and U.S. history. Done!',
      );
      expect(sentences, [
        'Dr. Smith met Mrs. Jones at 3 p.m. today.',
        'They talked about e.g. tea and U.S. history.',
        'Done!',
      ]);
    });

    test('does not split on decimals or version numbers', () {
      final splitter = SentenceSplitter();
      final out = <String>[];
      out.addAll(splitter.addChunk('Pi is about 3.'));
      expect(out, isEmpty);
      out.addAll(splitter.addChunk('14159 and version 1.0.68 works. Next!'));
      expect(out, ['Pi is about 3.14159 and version 1.0.68 works.']);
      out.addAll(splitter.flush());
      expect(out, ['Pi is about 3.14159 and version 1.0.68 works.', 'Next!']);
    });

    test('does not split after ordered list markers like "1."', () {
      final sentences = SentenceSplitter.splitAll(
        '1. First item. 2. Second item.\n3. Third item.',
      );
      expect(sentences, [
        '1. First item.',
        '2. Second item.',
        '3. Third item.',
      ]);
    });

    test('splits CJK full stops immediately without trailing spaces', () {
      final splitter = SentenceSplitter();
      final first = splitter.addChunk('今日は晴れです。明日も');
      expect(first, ['今日は晴れです。']);
      final second = splitter.addChunk('晴れます！本当？');
      expect(second, ['明日も晴れます！', '本当？']);
      expect(splitter.flush(), isEmpty);
    });

    test('reassembles a sentence split across arbitrary streaming chunks', () {
      final splitter = SentenceSplitter();
      expect(splitter.addChunk('Hel'), isEmpty);
      expect(splitter.addChunk('lo wor'), isEmpty);
      expect(splitter.addChunk('ld.'), isEmpty);
      expect(splitter.addChunk(' How are '), ['Hello world.']);
      expect(splitter.addChunk('you?'), isEmpty);
      expect(splitter.flush(), ['How are you?']);
    });

    test('skips fenced code blocks while streaming', () {
      final splitter = SentenceSplitter();
      final out = <String>[
        ...splitter.addChunk('Before code.\n```py'),
        ...splitter.addChunk('thon\nprint("one. two.")\n``'),
        ...splitter.addChunk('`\nAfter code.'),
        ...splitter.flush(),
      ];
      expect(out, ['Before code.', 'After code.']);
    });
  });

  group('system voices & Strict Offline', () {
    test('parses network_required and sorts offline voices first per language',
        () {
      final voices = [
        SystemTtsVoice.fromPlatformMap({
          'name': 'en-us-net',
          'locale': 'en-US',
          'network_required': '1',
        })!,
        SystemTtsVoice.fromPlatformMap({
          'name': 'en-us-local',
          'locale': 'en-US',
          'network_required': '0',
        })!,
        SystemTtsVoice.fromPlatformMap({
          'name': 'ja-jp-net',
          'locale': 'ja-JP',
          'network_required': true,
        })!,
        SystemTtsVoice.fromPlatformMap({
          'name': 'ja-jp-local',
          'locale': 'ja-JP',
          'network_required': false,
        })!,
      ];

      final groups = groupAndSortSystemVoices(
        voices,
        preferredLanguageCode: 'ja',
      );
      expect(groups.map((g) => g.languageCode).toList(), ['ja', 'en']);
      expect(groups[0].voices.map((v) => v.name).toList(), [
        'ja-jp-local',
        'ja-jp-net',
      ]);
      expect(groups[1].voices.map((v) => v.name).toList(), [
        'en-us-local',
        'en-us-net',
      ]);
    });

    test('Strict Offline falls back saved network voice to Automatic', () {
      final netVoice = VoiceChoice.system(
        name: 'en-us-net',
        locale: 'en-US',
        networkRequired: true,
      );
      final localVoice = VoiceChoice.system(
        name: 'en-us-local',
        locale: 'en-US',
        networkRequired: false,
      );
      final neural = VoiceChoice.neural('kokoro');

      expect(
        resolveEffectiveVoice(netVoice, strictOffline: true),
        VoiceChoice.automatic,
      );
      expect(
        resolveEffectiveVoice(netVoice, strictOffline: false),
        netVoice,
      );
      expect(
        resolveEffectiveVoice(localVoice, strictOffline: true),
        localVoice,
      );
      expect(
        resolveEffectiveVoice(neural, strictOffline: true),
        neural,
      );

      expect(VoiceChoice.decode(netVoice.encode()), netVoice);
      expect(VoiceChoice.decode(neural.encode()), neural);
      expect(VoiceChoice.decode(VoiceChoice.automatic.encode()),
          VoiceChoice.automatic);
    });
  });

  test('punctuation after a removed citation or link stays', () {
    expect(cleanTextForSpeech('It is fast [1]. Use 2 * 3.'),
        'It is fast. Use 2 * 3.');
  });

  test('a streamed table is never cut into spoken pieces', () {
    const text = 'Here it is.\n\n| Model | Note |\n|---|---|\n'
        '| A | Good for chat. Fast on a phone. |\n\nPick A.';
    final splitter = SentenceSplitter();
    final spoken = <String>[
      for (final char in text.split('')) ...splitter.addChunk(char),
      ...splitter.flush(),
    ].map(cleanTextForSpeech).where((s) => s.isNotEmpty).toList();
    expect(spoken, ['Here it is.', 'Pick A.']);
  });
}
