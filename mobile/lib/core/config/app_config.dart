import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String get apiBaseUrl =>
      (dotenv.env['API_BASE_URL'] ?? '').replaceAll(RegExp(r'/$'), '');

  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';

  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  static String get authRedirectUrl => kIsWeb
      ? '${Uri.base.origin}/'
      : 'io.supabase.mirainime://login-callback/';

  static const String assetBaseUrl = 'https://xyz-api.animein.net';

  static bool isBlockedCdnHost(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return uri.host.toLowerCase() == 'xyz-api.animein.net';
  }

  static String resolveAssetUrl(String? path) {
    if (path == null) return '';
    var url = path.trim();
    if (url.isEmpty) return '';

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      final clean = url.replaceFirst(RegExp(r'^/+'), '');
      url = '$assetBaseUrl/$clean';
    }

    url = url.replaceAllMapped(
      RegExp(r'^(https?://)(.*)$'),
      (m) => '${m.group(1)}${m.group(2)!.replaceAll(RegExp(r'/+'), '/')}',
    );

    return url;
  }
}
