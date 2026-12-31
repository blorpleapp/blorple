import 'dart:convert';
import 'dart:typed_data';

/// What Windows-1252 puts at the bytes 0x80 to 0x9F, where Latin-1 only has
/// invisible control characters. Five of them are unused and stay as they are.
const _windows1252 = <int>[
  0x20AC, 0x81, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, //
  0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x8D, 0x017D, 0x8F, //
  0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, //
  0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x9D, 0x017E, 0x0178,
];

/// The text of a file someone picked or shared.
///
/// UTF-8, or UTF-16 when the file starts with its byte order mark (Windows
/// Notepad writes one). Anything that is not valid UTF-8 is read as
/// Windows-1252, the one-byte encoding of older Windows files.
String decodeTextFile(List<int> bytes) {
  if (bytes.length >= 2) {
    if (bytes[0] == 0xFF && bytes[1] == 0xFE)
      return _utf16(bytes, Endian.little);
    if (bytes[0] == 0xFE && bytes[1] == 0xFF) return _utf16(bytes, Endian.big);
  }
  try {
    // Leaves out a UTF-8 byte order mark by itself.
    return utf8.decode(bytes);
  } on FormatException {
    return String.fromCharCodes([
      for (final byte in bytes)
        byte >= 0x80 && byte < 0xA0 ? _windows1252[byte - 0x80] : byte,
    ]);
  }
}

String _utf16(List<int> bytes, Endian endian) {
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  return String.fromCharCodes([
    for (var at = 2; at + 1 < bytes.length; at += 2) data.getUint16(at, endian),
  ]);
}
