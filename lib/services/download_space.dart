/// The one rule for how much free storage a model download needs.
///
/// A finished download is renamed into place, never copied, so it needs the
/// bytes still missing plus a margin of 15% of the whole size.
class DownloadSpace {
  const DownloadSpace._({required this.neededBytes, required this.freeBytes});

  factory DownloadSpace.check({
    required int sizeBytes,
    required int freeBytes,
    int downloadedBytes = 0,
  }) {
    // A saved part larger than the file is thrown away by the download.
    final saved = downloadedBytes > sizeBytes ? 0 : downloadedBytes;
    final missing = sizeBytes - saved;
    return DownloadSpace._(
      neededBytes: missing <= 0 ? 0 : missing + (sizeBytes * 15 / 100).ceil(),
      freeBytes: freeBytes,
    );
  }

  final int neededBytes;
  final int freeBytes;

  bool get fits => freeBytes >= neededBytes;

  static const int _mb = 1024 * 1024;

  /// Rounded up, and [freeLabel] down, so the two never look equal when the
  /// download does not fit.
  String get neededLabel => _label(neededBytes, roundUp: true);
  String get freeLabel => _label(freeBytes, roundUp: false);

  static String _label(int bytes, {required bool roundUp}) {
    int round(double value) => roundUp ? value.ceil() : value.floor();
    final mb = round(bytes / _mb);
    if (mb < 1024) return '$mb MB';
    return '${(round(bytes * 10 / (1024 * _mb)) / 10).toStringAsFixed(1)} GB';
  }
}

/// Thrown before a download starts when its file does not fit.
class NotEnoughStorageException implements Exception {
  const NotEnoughStorageException(this.space);

  final DownloadSpace space;

  @override
  String toString() => 'Not enough free storage. This download needs '
      '${space.neededLabel}, and ${space.freeLabel} is free.';
}
