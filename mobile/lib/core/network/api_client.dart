import 'package:dio/dio.dart';
import '../cache/cache_service.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final String code;
  final String message;

  ApiException(this.code, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  final Dio _dio;
  final CacheService _cache;

  ApiClient({CacheService? cache})
      : _cache = cache ?? CacheService(),
        _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 12),
            headers: {'Accept': 'application/json'},
          ),
        );

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    Duration? cacheTtl,
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$path?${Uri(queryParameters: query?.map((k, v) => MapEntry(k, '$v'))).query}';

    if (!forceRefresh && cacheTtl != null) {
      final cached = await _cache.get(cacheKey);
      if (cached != null) return cached;
    }

    try {
      final response = await _dio.get(path, queryParameters: query);
      final body = response.data;

      if (body is Map<String, dynamic>) {
        if (body['ok'] == true) {
          final data = body['data'];
          if (cacheTtl != null) {
            await _cache.set(cacheKey, data, cacheTtl);
          }
          return data;
        }
        throw ApiException(
          body['code']?.toString() ?? 'API_ERROR',
          body['message']?.toString() ?? 'Gagal memuat data.',
        );
      }

      throw ApiException('INVALID_RESPONSE', 'Format respons server tidak valid.');
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        throw ApiException(
          data['code']?.toString() ?? 'NETWORK_ERROR',
          data['message']?.toString() ?? 'Koneksi ke server gagal.',
        );
      }
      throw ApiException('NETWORK_ERROR', e.message ?? 'Koneksi bermasalah.');
    }
  }
}
