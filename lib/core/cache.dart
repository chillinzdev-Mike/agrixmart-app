import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the last server answer on the phone so screens open instantly
/// (the fresh data then replaces it a moment later).
class JsonCache {
  static String keyFor(String route, Map<String, String>? q) {
    final e = (q?.entries.toList() ?? [])..sort((a, b) => a.key.compareTo(b.key));
    return 'c:$route?${e.map((x) => '${x.key}=${x.value}').join('&')}';
  }

  static Future<Map<String, dynamic>?> read(String key) async {
    try {
      final s = (await SharedPreferences.getInstance()).getString(key);
      if (s == null) return null;
      final j = jsonDecode(s);
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String key, Map<String, dynamic> data) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(key, jsonEncode(data));
      final idx = p.getStringList('c:index') ?? [];
      idx.remove(key);
      idx.add(key);
      while (idx.length > 40) {
        await p.remove(idx.removeAt(0)); // keep only the 40 most recent screens
      }
      await p.setStringList('c:index', idx);
    } catch (_) {}
  }
}
