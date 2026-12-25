import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/folder_connector_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/folders');
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall call) reply) {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply(call);
    });
  }

  final folders = FolderConnectorService(channel: channel, supported: true);
  late final ToolCallingService tools;
  setUpAll(() => tools = ToolCallingService(folders: folders));

  Future<ToolExecutionResult> run(
    String name,
    Map<String, dynamic> args, {
    bool approve = false,
  }) =>
      tools.execute(
        ParsedToolCall(id: '1', name: name, arguments: args),
        confirm: (_, __) async => approve,
      );

  test('a message asks for a folder by name, or for a file or note', () {
    bool asked(String message) => FolderConnectorService.isAskedFor(
          message,
          const [ConnectedFolder(name: 'Trips', uri: 'content://trips')],
        );
    expect(asked('Suggest three names for a cat'), isFalse);
    expect(asked('Tell me about a book set at sea'), isFalse);
    expect(asked('Write a python function that adds two numbers'), isFalse);
    expect(asked('What do my notes say about Japan?'), isTrue);
    expect(asked('Open the packing file'), isTrue);
    expect(asked('What is in Trips?'), isTrue);
  });

  test('once the Knowledge Base answered, only a folder name counts', () {
    bool asked(String message) => FolderConnectorService.isAskedFor(
          message,
          const [ConnectedFolder(name: 'Trips', uri: 'content://trips')],
          documentsSearched: true,
        );
    expect(asked('According to my document, when is the flight?'), isFalse);
    expect(asked('What do my notes in Trips say about Japan?'), isTrue);
    expect(asked('Look in my folder too'), isTrue);
  });

  test('a long file is read in parts that join up', () async {
    final text = List.generate(3000, (i) => 'line $i\n').join();
    answer((_) => {'text': text, 'modified': 1});
    final read = StringBuffer();
    var offset = 0;
    while (true) {
      final part = await folders.read('Vault/long.md', offset: offset);
      read.write(part['text']);
      final next = part['next_offset'] as int?;
      if (next == null) break;
      offset = next;
    }
    expect(read.toString(), text);
    expect(calls.length, greaterThan(1));
    // Past the end is empty, not an error.
    expect((await folders.read('Vault/long.md', offset: 1 << 30))['text'], '');
  });

  test('a search says when it did not see everything', () async {
    answer((_) => {
          'files': [
            {'path': 'Vault/a.md', 'modified': 0, 'excerpt': 'about tea'},
          ],
          'complete': false,
        });
    final result = await run('folder_search', {'query': 'tea'});
    expect(result.success, isTrue);
    final body = jsonDecode(result.output!) as Map;
    expect((body['files'] as List).single, {
      'path': 'Vault/a.md',
      'excerpt': 'about tea',
    });
    expect(body['note'], isNotNull);
  });

  test('nothing is written until the user approves', () async {
    answer((_) => {'created': true});
    const args = {'path': 'Vault/new.md', 'content': 'Hi'};
    expect((await run('folder_write', args)).success, isFalse);
    expect(calls, isEmpty);
    expect((await run('folder_write', args, approve: true)).success, isTrue);
    expect(calls.single.arguments, {...args, 'mode': 'create'});
  });

  test('the reason a folder failed reaches the reply', () async {
    answer((_) => throw PlatformException(
          code: 'FOLDER',
          message: 'Vault/x.md does not exist.',
        ));
    final result = await run('folder_read', {'path': 'Vault/x.md'});
    expect(result.success, isFalse);
    expect(result.error, contains('does not exist'));
  });

  test('elsewhere than Android there are no folders', () async {
    final none = FolderConnectorService(channel: channel, supported: false);
    expect(await none.list(), isEmpty);
    expect(none.pick(), throwsStateError);
  });
}
