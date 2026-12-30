/// Cache offline simples (leitura anterior) em SharedPreferences.
/// Nunca guarda tokens — só dados de leitura (posts/catálogo/dashboard).
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CacheEntry {
  CacheEntry({required this.rows, required this.savedAt});
  final List<dynamic> rows;
  final DateTime savedAt;
}

class CacheStore {
  CacheStore(this._prefs);
  final SharedPreferences _prefs;

  static const dashboardKey = 'cache_dashboard';
  static const postsKey = 'cache_posts';
  static const catalogKey = 'cache_catalog';

  Future<void> put(String key, List<dynamic> rows) async {
    await _prefs.setString(
      key,
      jsonEncode({
        'saved_at': DateTime.now().toIso8601String(),
        'rows': rows,
      }),
    );
  }

  CacheEntry? get(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return CacheEntry(
        rows: m['rows'] as List<dynamic>? ?? const [],
        savedAt: DateTime.tryParse(m['saved_at']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAll() async {
    await _prefs.remove(dashboardKey);
    await _prefs.remove(postsKey);
    await _prefs.remove(catalogKey);
  }
}
