import 'cloud_account_store.dart';
import 'cloud_error.dart';
import 'cloud_sync_state.dart';
import 'cloud_vault.dart';
import 'supabase_client.dart';

/// Finds, creates and replaces the key that locks saved API keys.
class CloudVaultStore {
  CloudVaultStore(this._client, this._account, this._state,
      {this.iterations = CloudVault.defaultIterations});

  final SupabaseClient _client;
  final CloudAccountStore _account;
  final CloudSyncState _state;
  final int iterations;

  static const _table = 'blorple_vault';
  static const _id = 'key';

  Future<({Map<String, dynamic> data, int rev})?> _read() async {
    final rows = await _client.select(_table, {
      'select': 'data,rev,deleted',
      'id': 'eq.$_id',
    });
    if (rows.isEmpty || rows.single['deleted'] == true) return null;
    return (
      data: Map<String, dynamic>.from(rows.single['data'] as Map),
      rev: (rows.single['rev'] as num).toInt(),
    );
  }

  Future<bool> _write(CloudVault vault, String password, int baseRev) async {
    final revs = await _client.upsert(_table, [
      {
        'id': _id,
        'data': {
          ...await vault.wrap(password, iterations: iterations),
          'keyId': await vault.keyId(),
        },
        'hash': '',
        'base_rev': baseRev,
        'deleted': false,
        'device_id': _state.deviceId,
      },
    ]);
    if (!revs.containsKey(_id)) return false;
    await _account.writeVaultKey(vault.dataKey);
    return true;
  }

  CloudVault _new() => CloudVault.create(_client.session!.userId);

  Future<CloudVault?> _cached(String? keyId) async {
    final key = await _account.readVaultKey();
    if (key == null) return null;
    final vault = CloudVault(key, _client.session!.userId);
    return await vault.keyId() == keyId ? vault : null;
  }

  /// The key saved on this phone, or null when it no longer fits the backup.
  Future<CloudVault?> openSaved() async {
    final remote = await _read();
    return remote == null ? null : _cached(remote.data['keyId'] as String?);
  }

  /// Opens the vault right after a login, creating it on the first one.
  /// Throws [CloudErrorKind.vaultLocked] when the account password was changed
  /// elsewhere and this phone no longer has the key.
  Future<CloudVault> open(String password) async {
    var remote = await _read();
    if (remote == null) {
      final vault = _new();
      if (await _write(vault, password, 0)) return vault;
      // Another phone created it a moment ago.
      remote = await _read();
      if (remote == null) throw const CloudError(CloudErrorKind.server);
    }
    try {
      return await unlock(password, remote.data);
    } on CloudError catch (error) {
      if (error.kind != CloudErrorKind.vaultLocked) rethrow;
      final cached = await _cached(remote.data['keyId'] as String?);
      if (cached == null) rethrow;
      // Same key, new password: lock it again with the new one.
      await _write(cached, password, remote.rev);
      return cached;
    }
  }

  Future<CloudVault> unlock(
    String password, [
    Map<String, dynamic>? wrapped,
  ]) async {
    final data = wrapped ?? (await _read())?.data;
    if (data == null) throw const CloudError(CloudErrorKind.vaultLocked);
    final vault =
        await CloudVault.unwrap(data, password, _client.session!.userId);
    await _account.writeVaultKey(vault.dataKey);
    return vault;
  }

  /// Opens the vault with an older password and locks it with the current one.
  Future<CloudVault> unlockAndRewrap(String old, String current) async {
    final remote = await _read();
    if (remote == null) throw const CloudError(CloudErrorKind.vaultLocked);
    final vault = await unlock(old, remote.data);
    await _write(vault, current, remote.rev);
    return vault;
  }

  /// Gives up the unreadable keys in the backup and starts with a new key.
  Future<CloudVault> replace(String password) async {
    final vault = _new();
    if (!await _write(vault, password, (await _read())?.rev ?? 0)) {
      throw const CloudError(CloudErrorKind.server);
    }
    // The next sync uploads this phone's keys again and removes the rest.
    const secrets = 'blorple_secrets';
    for (final row in await _client.select(secrets, {
      'select': 'id,rev',
      'deleted': 'is.false',
    })) {
      await _state.setItem(
        secrets,
        row['id'] as String,
        CloudItemState(hash: '', rev: (row['rev'] as num).toInt()),
      );
    }
    return vault;
  }
}
