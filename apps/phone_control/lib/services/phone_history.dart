import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/phone_record.dart';

/// Where the history is kept: this app's own folder, which no other app can
/// read and Android does not back up.
final historyFileProvider = Provider<Future<File>>(
  (ref) async =>
      File('${(await getApplicationSupportDirectory()).path}/history.json'),
);

/// The last tasks, the newest first.
class PhoneHistory extends AsyncNotifier<List<PhoneRecord>> {
  static const most = 100;

  /// Writes happen one after the other, so that the last one wins.
  Future<void> _writing = Future.value();

  @override
  Future<List<PhoneRecord>> build() async {
    final file = await ref.read(historyFileProvider);
    try {
      return [
        for (final record in jsonDecode(await file.readAsString()) as List)
          PhoneRecord.fromJson(record as Map<String, Object?>),
      ];
    } on PathNotFoundException {
      return const []; // Nothing was kept yet.
    } on Exception catch (e) {
      debugPrint('The history cannot be read: $e');
      return const [];
    }
  }

  /// Keeps [record], in place of the one with the same time.
  Future<void> put(PhoneRecord record) async => _set([
        record,
        for (final other in await future)
          if (other.at != record.at) other,
      ].take(most).toList());

  Future<void> remove(PhoneRecord record) async => _set([
        for (final other in await future)
          if (other.at != record.at) other,
      ]);

  Future<void> clear() => _set(const []);

  Future<void> _set(List<PhoneRecord> records) {
    state = AsyncData(records);
    return _writing = _writing.then((_) async {
      try {
        final file = await ref.read(historyFileProvider);
        // Written beside it first: a half written file would lose everything.
        final fresh = File('${file.path}.new');
        await fresh.writeAsString(jsonEncode(records), flush: true);
        await fresh.rename(file.path);
      } on FileSystemException catch (e) {
        debugPrint('The history cannot be saved: $e');
      }
    });
  }
}

final phoneHistoryProvider =
    AsyncNotifierProvider<PhoneHistory, List<PhoneRecord>>(PhoneHistory.new);
