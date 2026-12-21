import 'dart:convert';

import 'cloud_error.dart';

/// The user's own Supabase project: its address and its public key.
class CloudConnection {
  const CloudConnection({required this.url, required this.key, this.email});

  final Uri url;
  final String key;

  /// The last account used, to prefill the login form.
  final String? email;

  /// The project ref for hosted projects, null for self-hosted ones.
  String? get projectRef => refOf(url);

  static String? refOf(Uri url) {
    final match =
        RegExp(r'^([a-z0-9]{20})\.supabase\.(co|in)$').firstMatch(url.host);
    return match?.group(1);
  }

  CloudConnection withEmail(String email) =>
      CloudConnection(url: url, key: key, email: email);

  Map<String, dynamic> toJson() => {
        'url': url.toString(),
        'key': key,
        if (email != null) 'email': email,
      };

  static CloudConnection? tryDecode(String? raw) {
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return CloudConnection(
        url: Uri.parse(json['url'] as String),
        key: json['key'] as String,
        email: json['email'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Accepts a project URL, a dashboard link, an API URL or a bare project ref.
  static Uri parseUrl(String input) {
    var text = input.trim();
    if (RegExp(r'^[a-z0-9]{20}$').hasMatch(text)) {
      return Uri.parse('https://$text.supabase.co');
    }
    if (text.isNotEmpty && !text.contains('://')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const CloudError(CloudErrorKind.invalidUrl);
    }
    if (uri.host == 'supabase.com' || uri.host == 'app.supabase.com') {
      final at = uri.pathSegments.indexOf('project');
      final ref = at >= 0 && at + 1 < uri.pathSegments.length
          ? uri.pathSegments[at + 1]
          : '';
      if (!RegExp(r'^[a-z0-9]{20}$').hasMatch(ref)) {
        throw const CloudError(CloudErrorKind.invalidUrl);
      }
      return Uri.parse('https://$ref.supabase.co');
    }
    if (!uri.host.contains('.') && uri.scheme == 'https') {
      throw const CloudError(CloudErrorKind.invalidUrl);
    }
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    );
  }

  /// Accepts only keys that are safe on a phone. A secret or service_role key
  /// skips Row Level Security, so it is refused.
  static String parseKey(String input) {
    final key = input.trim();
    if (key.startsWith('sb_secret_')) {
      throw const CloudError(CloudErrorKind.secretKey);
    }
    if (RegExp(r'^sb_publishable_[A-Za-z0-9_-]{8,}$').hasMatch(key)) return key;
    final parts = key.split('.');
    if (parts.length == 3) {
      try {
        final claims = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
        ) as Map<String, dynamic>;
        if (claims['role'] == 'anon') return key;
        if (claims['role'] == 'service_role') {
          throw const CloudError(CloudErrorKind.secretKey);
        }
      } on CloudError {
        rethrow;
      } catch (_) {
        // Not a readable key; reported below.
      }
    }
    throw const CloudError(CloudErrorKind.invalidKey);
  }
}

class CloudSession {
  const CloudSession({
    required this.userId,
    required this.email,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String userId;
  final String email;
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool get isStale => DateTime.now()
      .toUtc()
      .isAfter(expiresAt.subtract(const Duration(seconds: 60)));

  factory CloudSession.fromAuth(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return CloudSession(
      userId: user['id'] as String,
      email: user['email'] as String? ?? '',
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      expiresAt: DateTime.now()
          .toUtc()
          .add(Duration(seconds: (json['expires_in'] as num? ?? 3600).toInt())),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toIso8601String(),
      };

  static CloudSession? tryDecode(String? raw) {
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return CloudSession(
        userId: json['userId'] as String,
        email: json['email'] as String,
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}
