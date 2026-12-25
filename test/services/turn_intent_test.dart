import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/turn_intent.dart';

void main() {
  const classifier = TurnIntentClassifier();

  group('small talk gets no tools, lookups or thinking', () {
    for (final text in [
      'hello',
      'Hi!',
      'hey there',
      'good morning',
      'how are you?',
      'thanks a lot',
      'ok',
      'who are you?',
      'bye',
    ]) {
      test(text, () {
        final intent = classifier.classify(text);
        expect(intent.chitChat, isTrue);
        expect(intent.tools, isEmpty);
        expect(intent.needsReasoning, isFalse);
        expect(intent.wantsDocuments, isFalse);
        expect(intent.wantsWeb, isFalse);
      });
    }
  });

  test('a calculation offers only the calculator', () {
    final intent = classifier.classify('what is 1234 * 56?');
    expect(intent.chitChat, isFalse);
    expect(intent.tools, contains('calculator'));
    expect(intent.tools, isNot(contains('search_contacts')));
  });

  test('actions map to their tools', () {
    expect(classifier.classify('set a timer for 5 minutes').tools,
        contains('set_timer'));
    expect(classifier.classify('remind me to call mom at 6pm').tools,
        contains('reminders'));
    for (final (message, books) in [
      ('Tell me about a book set at sea', false),
      ('Which book should I read next', false),
      ('Book a dentist appointment on Friday', true),
      ('book a table for two', true),
      ('Can you book it?', true),
    ]) {
      expect(
        classifier.classify(message).tools.contains('create_calendar_event'),
        books,
        reason: message,
      );
    }
    expect(classifier.classify("what's on my calendar tomorrow").tools,
        contains('list_calendar_events'));
    expect(classifier.classify('what is my battery level').tools,
        contains('device_telemetry'));
  });

  test('a writing request offers no tools', () {
    final intent = classifier.classify('write a short poem about the sea');
    expect(intent.tools, isEmpty);
    expect(intent.chitChat, isFalse);
  });

  test('current or factual questions want the web', () {
    expect(classifier.classify('latest news about Flutter').wantsWeb, isTrue);
    expect(
        classifier.classify('who won the world cup in 2022?').wantsWeb, isTrue);
    expect(classifier.classify('tell me a joke').wantsWeb, isFalse);
  });

  test('analysis and code turn thinking on; plain chat does not', () {
    expect(classifier.classify('explain why the sky is blue').needsReasoning,
        isTrue);
    expect(classifier.classify('debug this: ```print(x```').needsReasoning,
        isTrue);
    expect(classifier.classify('tell me a joke').needsReasoning, isFalse);
  });

  test('"yes, do it" inherits the previous request', () {
    final intent = classifier.classify(
      'yes do it',
      previousUserMessage: 'can you set an alarm for 7am?',
    );
    expect(intent.chitChat, isFalse);
    expect(intent.tools, contains('set_alarm'));
  });

  test('non-Latin scripts are not restricted', () {
    final intent = classifier.classify('明天的天气怎么样？请帮我查一下');
    expect(intent.chitChat, isFalse);
    expect(intent.tools, isNotEmpty);
  });

  test('unambiguous requests force their tool', () {
    expect(classifier.classify('what is 1234 * 56').forcedTool, 'calculator');
    expect(classifier.classify('12 plus 30?').forcedTool, 'calculator');
    expect(classifier.classify('set a timer for 10 minutes').forcedTool,
        'set_timer');
    expect(classifier.classify('set an alarm for 7am').forcedTool, 'set_alarm');
    expect(classifier.classify('tell me about the 1990s').forcedTool, isNull);
    expect(classifier.classify('hello').forcedTool, isNull);
  });

  test('a plain request to set something up must call its tool', () {
    const classifier = TurnIntentClassifier();
    String? forced(String text) => classifier.classify(text).forcedTool;

    expect(
      forced('Can you setup a automation that checks example.com daily'),
      'create_automation',
    );
    expect(forced('create a new project for my trip'), 'create_project');
    expect(forced('how do I create an automation?'), isNull);
    expect(forced('make a project plan for the launch'), isNull);
  });

  test('a question about a document does not read the phone', () {
    Set<String> tools(String text) => classifier.classify(text).tools;
    expect(
      tools('According to my document, which Android version is needed?'),
      {'local_rag_search'},
    );
    expect(tools('Which Android version do I have?'), contains('system_info'));
    expect(
      tools('Does my phone have the storage my document asks for?'),
      containsAll(['local_rag_search', 'system_info']),
    );
  });

  test('a question asked again drops the earlier turn and its answer', () {
    ChatRequestMessage turn(String role, String content) =>
        ChatRequestMessage(role: role, content: content);
    final kept = withoutEarlierAsks([
      turn('user', 'When does the ferry leave?'),
      turn('assistant', 'At noon.'),
      turn('user', 'Thanks. Is it cheap?'),
      turn('assistant', 'Yes.'),
      turn('user', 'when does the ferry leave? '),
    ]);
    expect(kept.map((message) => message.content), [
      'Thanks. Is it cheap?',
      'Yes.',
      'when does the ferry leave? ',
    ]);
  });

  test('the note-writing tool needs a request to write a note', () {
    bool offered(String message) =>
        const TurnIntentClassifier().classify(message).tools.contains('notes');
    for (final message in [
      'Make a note: buy flour',
      'Take a quick note about the meeting',
      'Add milk and eggs to my notes',
      'Save this as a note',
      'Jot down the door code',
      'Note: call the bank',
    ]) {
      expect(offered(message), isTrue, reason: message);
    }
    for (final message in [
      'Search my notes folder: what is the sourdough starter called?',
      'What do my notes say about Japan?',
      'Find the note about the bike',
      'Summarise my notes',
    ]) {
      expect(offered(message), isFalse, reason: message);
    }
  });

  test('a question about a routine does not ask for an automation', () {
    bool offered(String message) => const TurnIntentClassifier()
        .classify(message)
        .tools
        .contains('create_automation');
    expect(offered('When does the water pump run every morning?'), isFalse);
    expect(offered('Which monitor is good for coding?'), isFalse);
    expect(offered('Check this feed every morning'), isTrue);
    expect(offered('Can you tell me when the page changes?'), isTrue);
    expect(offered('How do I create an automation?'), isTrue);
  });

  test('only a question about today needs the clock', () {
    bool needs(String message) => TurnIntentClassifier.dependsOnToday(message);
    expect(needs('When does the water pump run every morning?'), isFalse);
    expect(needs('What time does the museum open?'), isFalse);
    expect(needs('How many days until the contract ends?'), isTrue);
    expect(needs('Is the invoice overdue?'), isTrue);
    expect(needs('What time is it?'), isTrue);
  });

  test('a plain request to open or play in an app asks for that tool', () {
    for (final text in [
      'can you open YouTube and play Katy Perry',
      'Open Spotify',
      'play lofi beats on YouTube Music',
      'please launch Google Maps app',
    ]) {
      expect(classifier.classify(text).forcedTool, 'open_app', reason: text);
    }
    for (final text in [
      'open the window in my story',
      'How do I open YouTube on a TV?',
      'open an issue about the crash',
      'write a play about two sisters in Berlin and their mother who left',
    ]) {
      expect(classifier.classify(text).forcedTool, isNot('open_app'),
          reason: text);
    }
  });

  test('tells opening an app from doing something in it', () {
    for (final text in ['open Google Maps', 'Can you launch Spotify?']) {
      expect(TurnIntentClassifier.onlyOpensAnApp(text), isTrue, reason: text);
    }
    for (final text in [
      'open YouTube and play Katy Perry',
      'play Katy Perry on YouTube',
      'open Maps to find a bakery',
      'What is an app?',
    ]) {
      expect(TurnIntentClassifier.onlyOpensAnApp(text), isFalse, reason: text);
    }
  });
}
