import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'cloud_error.dart';

/// Encrypts API keys and tokens before they leave the phone.
///
/// A random 256-bit data key encrypts every secret (AES-256-GCM, bound to the
/// user and the secret's name). That data key is stored in Supabase only after
/// being encrypted with a key made from the account password, so a new password
/// means wrapping one key again, not every secret.
class CloudVault {
  CloudVault(this.dataKey, this.userId) : assert(dataKey.length == 32);

  final List<int> dataKey;
  final String userId;

  static const defaultIterations = 600000;
  static final _cipher = AesGcm.with256bits();
  static final _random = Random.secure();

  static List<int> _bytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256));

  static CloudVault create(String userId) => CloudVault(_bytes(32), userId);

  static Future<SecretKey> _passwordKey(
    String password,
    List<int> salt,
    int iterations,
  ) async {
    // Slow on purpose, so it runs away from the UI thread.
    final bytes = await Isolate.run(() async {
      final key = await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
      return key.extractBytes();
    });
    return SecretKey(bytes);
  }

  Future<Map<String, dynamic>> _seal(
    List<int> clear,
    SecretKey key,
    String label,
  ) async {
    final box = await _cipher.encrypt(
      clear,
      secretKey: key,
      nonce: _bytes(12),
      aad: utf8.encode('$userId/$label'),
    );
    return {
      'alg': 'AES-256-GCM',
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
      'ciphertext': base64Encode(box.cipherText),
    };
  }

  static Future<List<int>> _open(
    Map<String, dynamic> sealed,
    SecretKey key,
    String userId,
    String label,
  ) async {
    try {
      return await _cipher.decrypt(
        SecretBox(
          base64Decode(sealed['ciphertext'] as String),
          nonce: base64Decode(sealed['nonce'] as String),
          mac: Mac(base64Decode(sealed['mac'] as String)),
        ),
        secretKey: key,
        aad: utf8.encode('$userId/$label'),
      );
    } catch (_) {
      throw const CloudError(CloudErrorKind.vaultLocked);
    }
  }

  /// The data key, locked with [password], ready to store in Supabase.
  Future<Map<String, dynamic>> wrap(
    String password, {
    int iterations = defaultIterations,
  }) async {
    final salt = _bytes(16);
    final key = await _passwordKey(password, salt, iterations);
    return {
      ...await _seal(dataKey, key, 'vault'),
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': iterations,
      'salt': base64Encode(salt),
    };
  }

  /// Opens a wrapped data key. Throws [CloudErrorKind.vaultLocked] when the
  /// password is not the one it was locked with.
  static Future<CloudVault> unwrap(
    Map<String, dynamic> wrapped,
    String password,
    String userId,
  ) async {
    final iterations = wrapped['iterations'];
    if (iterations is! int || iterations < 1 || iterations > 5000000) {
      throw const CloudError(CloudErrorKind.vaultLocked);
    }
    final key = await _passwordKey(
      password,
      base64Decode(wrapped['salt'] as String),
      iterations,
    );
    return CloudVault(await _open(wrapped, key, userId, 'vault'), userId);
  }

  Future<Map<String, dynamic>> encrypt(String name, String value) =>
      _seal(utf8.encode(value), SecretKey(dataKey), 'secret/$name');

  Future<String> decrypt(String name, Map<String, dynamic> sealed) async =>
      utf8.decode(
        await _open(sealed, SecretKey(dataKey), userId, 'secret/$name'),
      );

  /// Names the data key without revealing it, to tell whether a saved copy is
  /// still the one in use.
  Future<String> keyId() => fingerprint('key-id', userId);

  /// A keyed fingerprint, so a changed secret is noticed without storing
  /// anything a guess could be checked against.
  Future<String> fingerprint(String name, String value) async {
    final mac = await Hmac.sha256().calculateMac(
      utf8.encode('$name\n$value'),
      secretKey: SecretKey(dataKey),
    );
    return base64Encode(mac.bytes);
  }
}
