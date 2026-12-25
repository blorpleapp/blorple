import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'tool_selector.dart';

/// A folder on the phone that the user picked for the assistant.
class ConnectedFolder {
  const ConnectedFolder({
    required this.name,
    required this.uri,
    this.available = true,
  });

  final String name;
  final String uri;

  /// False when it was deleted or its SD card is out.
  final bool available;
}

/// Folders the user picked with Android's folder picker, such as an Obsidian
/// vault. Android keeps the access, so nothing is stored here.
class FolderConnectorService {
  FolderConnectorService({MethodChannel? channel, bool? supported})
      : _channel = channel ?? const MethodChannel('pocketllm_lite/folders'),
        isSupported = supported ?? (!kIsWeb && Platform.isAndroid);

  static const toolIds = {'folder_search', 'folder_read', 'folder_write'};

  /// Marks all folders as switched off in one chat.
  static const chatId = 'phone_folders';

  /// Whether [message] asks for something in [folders]: it names one of them,
  /// or a file, note or document. On-device models are only offered the folder
  /// tools then, because a small model calls whatever it is given.
  ///
  /// With [documentsSearched], "my document" was answered from the Knowledge
  /// Base already, so the message has to name a folder.
  static bool isAskedFor(
    String message,
    Iterable<ConnectedFolder> folders, {
    bool documentsSearched = false,
  }) =>
      ToolSelector.isAskedFor(
        message,
        name:
            '${documentsSearched ? '' : 'file note document markdown pdf txt '}'
            'folder vault ${folders.map((folder) => folder.name).join(' ')}',
      );

  static const _pageLength = 12000;

  final MethodChannel _channel;
  final bool isSupported;

  Future<T?> _call<T>(String method, [Map<String, dynamic>? args]) async {
    if (!isSupported) throw StateError('Folders work on Android only.');
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (error) {
      throw StateError(error.message ?? 'The folder could not be used.');
    }
  }

  Future<List<ConnectedFolder>> list() async {
    if (!isSupported) return const [];
    final raw = await _call<List<Object?>>('list') ?? const [];
    return [
      for (final item in raw)
        if (item is Map)
          ConnectedFolder(
            name: '${item['name']}',
            uri: '${item['uri']}',
            available: item['available'] != false,
          ),
    ];
  }

  /// Opens Android's folder picker. False when the user backed out.
  Future<bool> pick() async => await _call<bool>('pick') ?? false;

  Future<void> remove(ConnectedFolder folder) =>
      _call<bool>('remove', {'uri': folder.uri});

  /// Files whose path or text has every word of [query], newest first. An
  /// empty query lists the newest files.
  Future<Map<String, dynamic>> search(String query, {int limit = 10}) async {
    final raw = await _call<Map<Object?, Object?>>('search', {
      'query': query,
      'limit': limit,
    });
    final files = raw?['files'];
    return {
      'files': [
        if (files is List)
          for (final file in files)
            if (file is Map)
              {
                'path': file['path'],
                if (file['modified'] case final int ms when ms > 0)
                  'modified': DateTime.fromMillisecondsSinceEpoch(ms)
                      .toIso8601String()
                      .substring(0, 16),
                if (file['excerpt'] != null) 'excerpt': file['excerpt'],
              },
      ],
      if (raw?['total'] != null) 'total': raw!['total'],
      if (raw?['complete'] == false)
        'note': 'Not every file was looked at. Try a more specific query.',
    };
  }

  /// One part of a file. A long file is read in several calls.
  Future<Map<String, dynamic>> read(String path, {int offset = 0}) async {
    final raw = await _call<Map<Object?, Object?>>('read', {'path': path});
    final text = '${raw?['text'] ?? ''}';
    final start = offset.clamp(0, text.length);
    final end = (start + _pageLength).clamp(0, text.length);
    return {
      'path': path,
      'text': text.substring(start, end),
      if (end < text.length) ...{
        'next_offset': end,
        'length': text.length,
      },
    };
  }

  Future<Map<String, dynamic>> write(
    String path,
    String content, {
    String mode = 'create',
  }) async {
    final raw = await _call<Map<Object?, Object?>>('write', {
      'path': path,
      'content': content,
      'mode': mode,
    });
    return {'saved': true, 'path': path, 'created': raw?['created'] == true};
  }
}
