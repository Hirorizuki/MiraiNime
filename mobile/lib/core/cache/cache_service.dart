import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const String _prefix = 'mirai_cache_';

  Future<dynamic> get(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$key');
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final expiresAt = decoded['expiresAt'] as int? ?? 0;
      if (DateTime.now().millisecondsSinceEpoch > expiresAt) {
        await prefs.remove('$_prefix$key');
        return null;
      }
      return decoded['data'];
    } catch (_) {
      await prefs.remove('$_prefix$key');
      return null;
    }
  }

  Future<void> set(String key, dynamic data, Duration ttl) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'expiresAt': DateTime.now().add(ttl).millisecondsSinceEpoch,
      'data': data,
    };
    await prefs.setString('$_prefix$key', jsonEncode(payload));
  }

  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$key');
  }
}
