import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// Reads the QR code in the photo at [path] on this phone, or returns null
/// when there is none.
Future<String?> readQrPhoto(String path) => compute(_readFile, path);

String? _readFile(String path) => readQrImage(File(path).readAsBytesSync());

@visibleForTesting
String? readQrImage(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final photo = img.bakeOrientation(decoded);
  final longest = math.max(photo.width, photo.height);
  // Smaller first: it is faster, and it smooths out the pixel pattern of a
  // photographed screen. The full photo is for a code that is far away.
  for (final size in [1000, 1600, longest]) {
    if (size > longest) continue;
    final scaled = size == longest
        ? photo
        : img.copyResize(
            photo,
            width: photo.width * size ~/ longest,
            interpolation: img.Interpolation.average,
          );
    final text = _decode(scaled);
    if (text != null) return text;
  }
  return longest < 1000 ? _decode(photo) : null;
}

String? _decode(img.Image image) {
  final source = RGBLuminanceSource(
    image.width,
    image.height,
    image
        .convert(format: img.Format.uint8, numChannels: 4)
        .getBytes(order: img.ChannelOrder.abgr)
        .buffer
        .asInt32List(),
  );
  for (final binarizer in [
    HybridBinarizer(source),
    GlobalHistogramBinarizer(source),
  ]) {
    try {
      final hints = DecodeHints()..put(DecodeHintType.tryHarder);
      return QRCodeReader().decode(BinaryBitmap(binarizer), hints: hints).text;
    } on ReaderException {
      // Try the next way of telling dark from light.
    }
  }
  return null;
}
