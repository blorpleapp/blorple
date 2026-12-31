import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/utils/text_decoding.dart';

void main() {
  test('an empty file and a lone byte order mark are empty text', () {
    expect(decodeTextFile(const []), '');
    expect(decodeTextFile(const [0xEF, 0xBB, 0xBF]), '');
    expect(decodeTextFile(const [0xFF, 0xFE]), '');
  });

  test('a UTF-16 file cut off in the middle of a letter keeps the rest', () {
    expect(decodeTextFile(const [0xFF, 0xFE, 0x48, 0x00, 0x69]), 'H');
  });

  test('every Windows-1252 byte becomes one character', () {
    final bytes = [for (var byte = 0x80; byte <= 0xFF; byte++) byte];
    final text = decodeTextFile(bytes);
    expect(text.length, bytes.length);
    expect(text, startsWith('€'));
    expect(text, contains('„…†‡ˆ‰Š‹Œ'));
    expect(text, contains('‘’“”•–—˜™š›œ'));
    expect(text, endsWith('üýþÿ'));
  });
}
