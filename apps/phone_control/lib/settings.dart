import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the user chose in this app. Set in main().
final settingsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main().'),
);
