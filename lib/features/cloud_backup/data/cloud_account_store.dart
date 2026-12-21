import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'cloud_connection.dart';

/// Keeps the project connection, the login and the vault key in the phone's
/// secure storage. Signing out clears the login and the vault key and keeps
/// the connection, so logging in again only needs the password.
class CloudAccountStore {
  const CloudAccountStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const connectionSlot = 'cloud_backup_connection_v1';
  static const sessionSlot = 'cloud_backup_session_v1';
  static const vaultKeySlot = 'cloud_backup_vault_key_v1';

  Future<CloudConnection?> readConnection() async =>
      CloudConnection.tryDecode(await _storage.read(key: connectionSlot));

  Future<void> writeConnection(CloudConnection value) =>
      _storage.write(key: connectionSlot, value: jsonEncode(value.toJson()));

  Future<CloudSession?> readSession() async =>
      CloudSession.tryDecode(await _storage.read(key: sessionSlot));

  Future<void> writeSession(CloudSession value) =>
      _storage.write(key: sessionSlot, value: jsonEncode(value.toJson()));

  Future<List<int>?> readVaultKey() async {
    final raw = await _storage.read(key: vaultKeySlot);
    return raw == null ? null : base64Decode(raw);
  }

  Future<void> writeVaultKey(List<int> key) =>
      _storage.write(key: vaultKeySlot, value: base64Encode(key));

  Future<void> clearSession() => _storage.delete(key: sessionSlot);

  Future<void> clearVaultKey() => _storage.delete(key: vaultKeySlot);

  Future<void> clearAll() async {
    await clearSession();
    await clearVaultKey();
    await _storage.delete(key: connectionSlot);
  }
}
