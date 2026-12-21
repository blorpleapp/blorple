import 'dart:async';
import 'dart:convert';

import 'package:uuid/uuid.dart';

import 'cloud_error.dart';
import 'cloud_item.dart';
import 'cloud_sync_state.dart';
import 'supabase_client.dart';

class CloudSyncReport {
  int uploaded = 0;
  int restored = 0;
  int deleted = 0;
  int copies = 0;
  int unreadable = 0;
  int tooLarge = 0;

  /// Items left for the next run because they were open.
  final Set<String> waiting = {};

  /// Tables whose local data changed, so open screens can reload.
  final Set<String> touched = {};
}

/// Keeps this phone and the user's backup the same.
///
/// Each run first brings in what other phones changed, then sends what changed
/// here. Every write names the version it was based on, and the database
/// refuses it if that version is no longer the latest, so two phones can never
/// overwrite each other unseen.
class CloudSyncEngine {
  CloudSyncEngine({
    required this.client,
    required this.state,
    required this.collections,
    this.onStep,
    this.onApplied,
  });

  final SupabaseClient client;
  final CloudSyncState state;
  final List<CloudCollection> collections;

  /// Called with the table being worked on.
  final void Function(String table, bool restoring)? onStep;

  /// Called right after an item from the backup was written on this phone.
  final void Function(String table, String id)? onApplied;

  static const _pageSize = 200;
  static const _rowsPerRequest = 50;
  static const _bytesPerRequest = 1000000;
  static const _uuid = Uuid();

  bool _cancelled = false;
  void cancel() => _cancelled = true;

  void _check() {
    if (_cancelled) throw const CloudError(CloudErrorKind.cancelled);
  }

  Future<CloudSyncReport> run({bool allowMassDelete = false}) async {
    final report = CloudSyncReport();
    // Nothing is deleted from the backup until every kind has been checked.
    for (final collection in collections.where((c) => c.restores)) {
      _check();
      onStep?.call(collection.table, true);
      await _pull(collection, report);
    }
    if (!allowMassDelete) await _refuseMassDelete();
    for (final collection in [
      ...collections.where((c) => c.uploadsFirst),
      ...collections.where((c) => !c.uploadsFirst),
    ]) {
      _check();
      onStep?.call(collection.table, false);
      await _push(collection, report);
    }
    return report;
  }

  /// Sends one kind of data only, without reading anything back.
  Future<void> pushOnly(String table) => _push(
        collections.firstWhere((collection) => collection.table == table),
        CloudSyncReport(),
      );

  /// Brings back items that disappeared from this phone but are still in the
  /// backup, instead of deleting them there.
  Future<void> keepMissing() async {
    for (final collection in collections.where((c) => c.restores)) {
      final local = await collection.items();
      final missing = state
          .itemsOf(collection.table)
          .keys
          .where((id) => !local.containsKey(id))
          .toList();
      if (missing.isEmpty) continue;
      for (final id in missing) {
        await state.removeItem(collection.table, id);
      }
      await state.setCursor(collection.table, 0);
    }
  }

  // ── From the backup ───────────────────────────────────────────────────────

  Future<void> _pull(CloudCollection collection, CloudSyncReport report) async {
    final table = collection.table;
    var cursor = state.cursor(table);
    var seen = cursor;
    int? held;
    while (true) {
      _check();
      final rows = await client.select(table, {
        'select': 'id,data,hash,rev,deleted',
        'rev': 'gt.$seen',
        'order': 'rev.asc',
        'limit': '$_pageSize',
      });
      for (final row in rows) {
        _check();
        final rev = (row['rev'] as num).toInt();
        seen = rev;
        if (state.item(table, row['id'] as String)?.rev != rev) {
          if (!await _reconcile(collection, row, report)) held ??= rev;
        }
        // An item in use holds the cursor back, so it is offered again.
        final next = held == null ? rev : held - 1;
        if (next > cursor) cursor = next;
      }
      if (cursor != state.cursor(table)) await state.setCursor(table, cursor);
      if (rows.length < _pageSize) return;
    }
  }

  /// Settles one row from the backup. Returns false when it has to wait.
  Future<bool> _reconcile(
    CloudCollection collection,
    Map<String, dynamic> row,
    CloudSyncReport report,
  ) async {
    final table = collection.table;
    final id = row['id'] as String;
    final rev = (row['rev'] as num).toInt();
    final known = state.item(table, id);
    final CloudItem? mine;
    try {
      mine = await collection.item(id);
    } on FormatException {
      report.unreadable++;
      return true;
    }
    final changedHere = mine != null && mine.hash != known?.hash;

    // Sending my version on top of this one is allowed from now on.
    Future<bool> keepMine() async {
      await state.setItem(table, id, CloudItemState(hash: '', rev: rev));
      return true;
    }

    if (row['deleted'] == true) {
      if (mine == null) {
        await state.removeItem(table, id);
        return true;
      }
      final firstMeeting = known == null && collection.backupWinsFirst;
      if (changedHere && !firstMeeting) return keepMine();
      if (collection.isBusy(id)) {
        report.waiting.add(id);
        return false;
      }
      await collection.apply(id, null);
      onApplied?.call(table, id);
      await state.removeItem(table, id);
      report
        ..deleted += 1
        ..touched.add(table);
      return true;
    }

    if (changedHere) {
      if (row['hash'] == mine.hash) {
        final payload = await mine.load();
        await state.setItem(
          table,
          id,
          CloudItemState(
            hash: mine.hash,
            rev: rev,
            parts: _partHashes(payload),
          ),
        );
        return true;
      }
      final backupWins = known == null && collection.backupWinsFirst;
      if (!backupWins && !collection.keepsBoth) return keepMine();
      if (collection.isBusy(id)) {
        report.waiting.add(id);
        return false;
      }
    } else if (collection.isBusy(id)) {
      report.waiting.add(id);
      return false;
    }

    final data = Map<String, dynamic>.from(row['data'] as Map);
    final parts = collection.parts == null
        ? null
        : await _loadParts(collection.parts!, id);
    // Loading the parts took a while. An item that was edited or opened in the
    // meantime is left for the next run.
    if (collection.isBusy(id) ||
        (await collection.item(id))?.hash != mine?.hash) {
      report.waiting.add(id);
      return false;
    }
    if (changedHere && (known != null || !collection.backupWinsFirst)) {
      final copyId = await _keepCopy(collection, id, mine);
      onApplied?.call(table, copyId);
      report.copies++;
    }
    try {
      await collection.apply(id, CloudPayload(data, parts: parts));
      onApplied?.call(table, id);
      report
        ..restored += 1
        ..touched.add(table);
    } on FormatException {
      // Written by a newer app, or damaged. The backup keeps it as it is.
      report.unreadable++;
    } on CloudError catch (error) {
      if (error.kind != CloudErrorKind.vaultLocked) rethrow;
      report.unreadable++;
    }
    // Compare with what is really stored now, so restoring never looks like a
    // change made by the user.
    final after = await collection.item(id);
    await state.setItem(
      table,
      id,
      CloudItemState(
        hash: after?.hash ?? '',
        rev: rev,
        parts: after == null || parts == null
            ? const []
            : _partHashes(await after.load()),
        absent: after == null,
      ),
    );
    return true;
  }

  Future<String> _keepCopy(
    CloudCollection collection,
    String id,
    CloudItem mine,
  ) async {
    final payload = await mine.load();
    final copyId = _uuid.v4();
    final title = payload.data['title'];
    await collection.apply(
      copyId,
      CloudPayload(
        {
          ...payload.data,
          'id': copyId,
          if (title is String) 'title': '$title (2)',
        },
        parts: payload.parts,
      ),
    );
    return copyId;
  }

  Future<List<CloudPart>> _loadParts(CloudPartTable parts, String id) async {
    final out = <CloudPart>[];
    while (true) {
      _check();
      final rows = await client.select(parts.table, {
        'select': 'position,content,data,hash',
        parts.parentColumn: 'eq.$id',
        'order': 'position.asc',
        'limit': '$_pageSize',
        'offset': '${out.length}',
      });
      for (final row in rows) {
        out.add(CloudPart(
          content: row['content'] as String? ?? '',
          data: Map<String, dynamic>.from(row['data'] as Map),
          hash: row['hash'] as String,
        ));
      }
      if (rows.length < _pageSize) return out;
    }
  }

  /// A value inside a PostgREST `in.(…)` list.
  static String _quote(String value) =>
      '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

  static List<String> _partHashes(CloudPayload payload) =>
      [for (final part in payload.parts ?? const <CloudPart>[]) part.hash];

  // ── To the backup ─────────────────────────────────────────────────────────

  Future<void> _refuseMassDelete() async {
    for (final collection in collections.where((c) => c.restores)) {
      // Pictures disappear together with their chats, which are counted.
      if (collection.table == 'blorple_files') continue;
      final known = state.itemsOf(collection.table)
        ..removeWhere((_, item) => item.absent);
      if (known.length < 10) continue;
      final local = await collection.items();
      final missing = known.keys.where((id) => !local.containsKey(id)).length;
      if (missing >= 10 && missing * 2 > known.length) {
        throw CloudError(CloudErrorKind.massDelete, '$missing');
      }
    }
  }

  Future<void> _push(CloudCollection collection, CloudSyncReport report) async {
    final table = collection.table;
    // A refused write is settled and tried again; three rounds are enough
    // unless another phone is writing all the time, and then the next sync
    // carries on.
    for (var round = 0; round < 3; round++) {
      final local = await collection.items();
      final known = state.itemsOf(table);
      final changed = [
        for (final entry in local.entries)
          if (known[entry.key]?.hash != entry.value.hash) entry.key,
      ];
      final gone = [
        for (final entry in known.entries)
          if (!local.containsKey(entry.key) && !entry.value.absent) entry.key,
      ];
      if (!collection.restores) {
        // Logs rotate on the phone and stay complete in the backup.
        for (final id in gone) {
          await state.removeItem(table, id);
        }
        gone.clear();
      }
      if (changed.isEmpty && gone.isEmpty) return;

      final refused = <String>[];
      if (collection.parts case final parts?) {
        for (final id in changed) {
          _check();
          await _pushWithParts(
              table, parts, id, local[id]!, known[id], refused, report);
        }
        for (final id in gone) {
          _check();
          final rev = await client.rpc(parts.pushFunction, {
            'p_row': _row(id, const {}, '', known[id]!.rev, deleted: true),
            'p_parts': const <Object>[],
            'p_count': 0,
          });
          if (rev == null) {
            refused.add(id);
          } else {
            await state.removeItem(table, id);
            report.deleted++;
          }
        }
      } else {
        await _pushRows(
            collection, changed, gone, local, known, refused, report);
      }
      if (refused.isEmpty) return;
      await _settle(collection, refused, report);
    }
  }

  Map<String, dynamic> _row(
    String id,
    Map<String, dynamic> data,
    String hash,
    int baseRev, {
    bool deleted = false,
  }) =>
      {
        'id': id,
        'data': data,
        'hash': hash,
        'base_rev': baseRev,
        'deleted': deleted,
        'device_id': state.deviceId,
      };

  Future<void> _pushWithParts(
    String table,
    CloudPartTable parts,
    String id,
    CloudItem item,
    CloudItemState? known,
    List<String> refused,
    CloudSyncReport report,
  ) async {
    final payload = await item.load();
    final all = payload.parts!;
    final before = known?.parts ?? const <String>[];
    var pending = [
      for (var i = 0; i < all.length; i++)
        if (i >= before.length || before[i] != all[i].hash)
          {
            'position': i,
            'content': all[i].content,
            'data': all[i].data,
            'hash': all[i].hash,
          },
    ];
    if (known == null || known.rev == 0) {
      // Not in the backup yet, so nobody reads it: large ones go in pieces and
      // the item itself is added last.
      final batches = _batches(pending);
      if (batches.length > 1) {
        for (final batch in batches) {
          _check();
          await client.upsertParts(parts.table, parts.parentColumn, [
            for (final part in batch) {...part, parts.parentColumn: id},
          ]);
        }
        pending = const [];
      }
    }
    final rev = await client.rpc(parts.pushFunction, {
      'p_row': _row(id, payload.data, item.hash, known?.rev ?? 0),
      'p_parts': pending,
      'p_count': all.length,
    });
    if (rev == null) {
      refused.add(id);
      return;
    }
    await state.setItem(
      table,
      id,
      CloudItemState(
        hash: item.hash,
        rev: (rev as num).toInt(),
        parts: _partHashes(payload),
      ),
    );
    report.uploaded++;
  }

  static List<List<Map<String, dynamic>>> _batches(
    List<Map<String, dynamic>> rows,
  ) {
    final out = <List<Map<String, dynamic>>>[];
    var size = 0;
    for (final row in rows) {
      final length = jsonEncode(row).length;
      if (out.isEmpty ||
          out.last.length >= _rowsPerRequest ||
          size + length > _bytesPerRequest) {
        out.add([]);
        size = 0;
      }
      out.last.add(row);
      size += length;
    }
    return out;
  }

  Future<void> _pushRows(
    CloudCollection collection,
    List<String> changed,
    List<String> gone,
    Map<String, CloudItem> local,
    Map<String, CloudItemState> known,
    List<String> refused,
    CloudSyncReport report,
  ) async {
    final table = collection.table;
    int base(String id) => collection.restores ? (known[id]?.rev ?? 0) : -1;
    Future<void> send(List<Map<String, dynamic>> rows) async {
      for (final batch in _batches(rows)) {
        _check();
        final revs = await client.upsert(table, batch);
        for (final row in batch) {
          final id = row['id'] as String;
          final rev = revs[id];
          if (rev == null) {
            refused.add(id);
          } else if (row['deleted'] == true) {
            await state.removeItem(table, id);
            report.deleted++;
          } else {
            await state.setItem(
              table,
              id,
              CloudItemState(hash: local[id]!.hash, rev: rev),
            );
            report.uploaded++;
          }
        }
      }
    }

    final rows = <Map<String, dynamic>>[];
    for (final id in changed) {
      _check();
      final item = local[id]!;
      final payload = await item.load();
      if (payload.blob case final blob?) {
        try {
          await client.uploadFile(blob.sha, await blob.read(), blob.mime);
        } on CloudError catch (error) {
          if (error.kind != CloudErrorKind.tooLarge) rethrow;
          // The project allows less than usual. Not sent again until the file
          // changes, and it must not hold up everything else.
          report.tooLarge++;
          await state.setItem(
            table,
            id,
            CloudItemState(hash: item.hash, rev: base(id), absent: true),
          );
          continue;
        }
      }
      // Secrets store no fingerprint of their content.
      final hash = table == 'blorple_secrets' ? '' : item.hash;
      final row = _row(id, payload.data, hash, base(id));
      if (payload.blob == null) {
        rows.add(row);
      } else {
        // One at a time, so a stopped upload does not start over.
        await send([row]);
      }
    }
    await send(rows);

    if (gone.isEmpty) return;
    final shas = <String>[];
    if (table == 'blorple_files') {
      for (var i = 0; i < gone.length; i += _rowsPerRequest) {
        final rows = await client.select(table, {
          'select': 'id,data',
          'id':
              'in.(${gone.skip(i).take(_rowsPerRequest).map(_quote).join(',')})',
        });
        shas.addAll(rows
            .map((row) => (row['data'] as Map)['sha256'])
            .whereType<String>());
      }
    }
    await send([
      for (final id in gone)
        _row(id, const {}, '', known[id]!.rev, deleted: true),
    ]);
    if (shas.isNotEmpty) {
      // The same picture may still be used under another name.
      final used = <String>{};
      for (var offset = 0;; offset += 1000) {
        final rows = await client.select(table, {
          'select': 'data',
          'deleted': 'is.false',
          'order': 'id.asc',
          'limit': '1000',
          'offset': '$offset',
        });
        used.addAll(rows
            .map((row) => (row['data'] as Map)['sha256'])
            .whereType<String>());
        if (rows.length < 1000) break;
      }
      final unused = shas.toSet().difference(used).toList();
      for (var i = 0; i < unused.length; i += 100) {
        await client.deleteFiles(unused.skip(i).take(100).toList());
      }
    }
  }

  /// Reads the rows whose write was refused and settles each one.
  Future<void> _settle(
    CloudCollection collection,
    List<String> ids,
    CloudSyncReport report,
  ) async {
    for (final id in ids) {
      _check();
      final rows = await client.select(collection.table, {
        'select': 'id,data,hash,rev,deleted',
        'id': 'eq.$id',
      });
      if (rows.isEmpty) {
        // Removed by hand in the dashboard: send it as new.
        await state.removeItem(collection.table, id);
      } else {
        await _reconcile(collection, rows.single, report);
      }
    }
  }
}
