import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String get apiBaseUrl =>
      (dotenv.env['API_BASE_URL'] ?? '').replaceAll(RegExp(r'/$'), '');

  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';

  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  static const String authRedirectUrl = 'io.supabase.mirainime://login-callback/';

  static const String assetBaseUrl = 'https://xyz-api.animein.net';

  static String resolveAssetUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final clean = path.replaceFirst(RegExp(r'^/+'), '');
    return '$assetBaseUrl/$clean';
  }
}
