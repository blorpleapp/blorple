import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/domain/models/tool_call_record.dart';
import 'package:pocketllm_lite/services/mcp_client_service.dart';

ToolCallRecord _call(ToolCallStatus status, String? service) => ToolCallRecord(
      id: '$status$service',
      toolName: 'mcp__notion__create_pages',
      humanSummary: 'Create pages',
      status: status,
      writesTo: service,
    );

bool _writes(String tool, {bool readOnly = false}) => McpToolDescriptor(
      serverId: 's',
      serverName: 'Server',
      toolName: tool,
      description: '',
      inputSchema: const {},
      readOnly: readOnly,
    ).writes;

void main() {
  test('names a service only when no change went through', () {
    const failed = ToolCallStatus.failed;
    const success = ToolCallStatus.success;
    expect(ToolCallRecord.unsavedIn([_call(failed, 'Notion')]), {'Notion'});
    expect(
      ToolCallRecord.unsavedIn(
        [_call(failed, 'Notion'), _call(success, 'Notion')],
      ),
      isEmpty,
    );
    expect(
      ToolCallRecord.unsavedIn(
        [_call(failed, 'Notion'), _call(success, 'Linear')],
      ),
      {'Notion'},
    );
    expect(
      ToolCallRecord.unsavedIn(
        [_call(ToolCallStatus.blocked, 'Notion')],
      ),
      {'Notion'},
    );
    expect(
      ToolCallRecord.unsavedIn([
        _call(ToolCallStatus.cancelled, 'Notion'),
        _call(failed, null),
      ]),
      isEmpty,
    );
  });

  test('the service survives being stored', () {
    final record = _call(ToolCallStatus.failed, 'Notion');
    expect(ToolCallRecord.tryDecode(record.encode())!.writesTo, 'Notion');
    expect(record.copyWith(error: 'x').writesTo, 'Notion');
  });

  test('tells writing from reading by the name of a tool', () {
    for (final tool in [
      'notion-create-pages',
      'updateIssue',
      'add_comment',
      'API-patch-page',
      'append_block_children',
    ]) {
      expect(_writes(tool), isTrue, reason: tool);
    }
    for (final tool in [
      'API-post-search',
      'notion-search',
      'getIssue',
      'list_updates',
      'whoami',
    ]) {
      expect(_writes(tool), isFalse, reason: tool);
    }
    expect(_writes('create_page', readOnly: true), isFalse);
  });
}
