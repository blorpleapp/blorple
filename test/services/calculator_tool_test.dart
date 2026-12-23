import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

void main() {
  test('whole results have no decimal point', () async {
    Future<String?> calculate(String expression) async =>
        (await ToolCallingService().execute(
          ParsedToolCall(
            id: '1',
            name: 'calculator',
            arguments: {'expression': expression},
          ),
        ))
            .output;

    expect(await calculate('12 * 34'), endsWith(': 408'));
    expect(await calculate('5 / 2'), endsWith(': 2.5'));
    expect(await calculate('3 - 10'), endsWith(': -7'));
  });
}
