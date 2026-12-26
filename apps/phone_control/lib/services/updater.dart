import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../phone_control_provider.dart';
import '../settings.dart';

/// A newer version of this app on GitHub.
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.url,
    required this.sha256,
  });

  final String version;
  final Uri url;
  final String sha256;

  static final _apk = RegExp(r'^blorple-phone-control-(\d+\.\d+\.\d+)\.apk$');
  static final _digest = RegExp(r'^sha256:([0-9a-f]{64})$');

  /// The newest version in [release] (GitHub's JSON) that is above [current]
  /// and can be checked after the download.
  static AppUpdate? find(Map<String, Object?> release, String current) {
    AppUpdate? newest;
    for (final asset in release['assets'] as List? ?? const []) {
      if (asset
          case {
            'name': final String name,
            'browser_download_url': final String url,
            'digest': final String digest,
          }) {
        final version = _apk.firstMatch(name)?.group(1);
        final sha256 = _digest.firstMatch(digest)?.group(1);
        final uri = Uri.parse(url);
        if (version == null ||
            sha256 == null ||
            uri.scheme != 'https' ||
            uri.host != 'github.com' ||
            !isNewer(version, newest?.version ?? current)) {
          continue;
        }
        newest = AppUpdate(version: version, url: uri, sha256: sha256);
      }
    }
    return newest;
  }

  static bool isNewer(String version, String than) {
    List<int> parts(String text) =>
        [for (final part in text.split('.')) int.tryParse(part) ?? 0];
    final a = parts(version);
    final b = parts(than);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }
}

enum UpdateStep { idle, downloading, needsPermission, failed }

typedef UpdateState = ({AppUpdate? update, UpdateStep step, double progress});

/// Looks for a new version once a day, and installs it when the user asks.
/// Android checks that it is signed like the installed one.
class Updater extends Notifier<UpdateState> {
  static const channel = MethodChannel('blorple_control/updater');
  static const _checkedKey = 'update_checked';
  static final _release = Uri.https(
    'api.github.com',
    '/repos/blorpleapp/blorple/releases/tags/phone-control',
  );

  @override
  UpdateState build() => (update: null, step: UpdateStep.idle, progress: 0);

  Future<HttpClientResponse> _get(HttpClient client, Uri url) async {
    final request = await client.getUrl(url);
    request.headers.set('User-Agent', 'blorple-phone-control');
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    return response;
  }

  /// Quiet when it fails: an update can wait.
  Future<void> check() async {
    final settings = ref.read(settingsProvider);
    if (!ref.read(phoneControlProvider).checkUpdates) return;
    final last = settings.getInt(_checkedKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if ((now - last).abs() < const Duration(days: 1).inMilliseconds) return;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final info = await PackageInfo.fromPlatform();
      final response = await _get(client, _release);
      final json = jsonDecode(await response.transform(utf8.decoder).join());
      final update = AppUpdate.find(json as Map<String, Object?>, info.version);
      // While there is one, look again at the next start so it stays offered.
      if (update == null) await settings.setInt(_checkedKey, now);
      if (ref.mounted) {
        state = (update: update, step: UpdateStep.idle, progress: 0);
      }
    } on Exception {
      return;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> install() async {
    final update = state.update;
    if (update == null || state.step == UpdateStep.downloading) return;
    void show(UpdateStep step, [double progress = 0]) {
      if (ref.mounted) state = (update: update, step: step, progress: progress);
    }

    show(UpdateStep.downloading);
    try {
      final file = await _verified(
        update,
        (progress) => show(UpdateStep.downloading, progress),
      );
      final answer = await channel.invokeMapMethod<String, Object?>(
        'installApk',
        {'path': file.path},
      );
      switch (answer?['status']) {
        case 'permission_required':
          show(UpdateStep.needsPermission);
          await channel.invokeMethod<void>('openUnknownAppSourcesSettings');
        case 'failed':
          show(UpdateStep.failed);
        default:
          show(UpdateStep.idle);
      }
    } on Exception {
      show(UpdateStep.failed);
    }
  }

  /// The downloaded file, which is what GitHub says it should be.
  Future<File> _verified(
    AppUpdate update,
    void Function(double progress) onProgress,
  ) async {
    final folder = Directory('${(await getTemporaryDirectory()).path}/updates');
    final file = File('${folder.path}/${update.version}.apk');
    if (await file.exists()) {
      if (await _matches(file, update)) return file;
    }
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    final out = file.openWrite();
    try {
      final response = await _get(client, update.url);
      var received = 0;
      var shown = 0.0;
      await out.addStream(
        response.timeout(const Duration(seconds: 60)).map((bytes) {
          received += bytes.length;
          final progress = response.contentLength <= 0
              ? 0.0
              : received / response.contentLength;
          if (progress - shown >= .01) onProgress(shown = progress);
          return bytes;
        }),
      );
    } finally {
      await out.close();
      client.close(force: true);
    }
    if (await _matches(file, update)) return file;
    await file.delete();
    throw const FileSystemException(
        'The download does not match its checksum.');
  }

  static Future<bool> _matches(File file, AppUpdate update) async =>
      (await sha256.bind(file.openRead()).first).toString() == update.sha256;
}

final updaterProvider = NotifierProvider<Updater, UpdateState>(Updater.new);
