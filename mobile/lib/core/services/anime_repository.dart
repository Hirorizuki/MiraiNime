import '../network/api_client.dart';

class AnimeRepository {
  final ApiClient _api;

  AnimeRepository({ApiClient? api}) : _api = api ?? ApiClient();

  Future<Map<String, dynamic>> getHome({int limit = 10, bool forceRefresh = false}) async {
    final data = await _api.get(
      '/api/home',
      query: {'limit': limit, 'day': 'RANDOM'},
      cacheTtl: const Duration(minutes: 5),
      forceRefresh: forceRefresh,
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<dynamic>> search(String keyword, {int page = 1, String sort = ''}) async {
    final data = await _api.get(
      '/api/search',
      query: {'q': keyword, 'page': page, 'sort': sort},
      cacheTtl: const Duration(minutes: 3),
    );
    return List<dynamic>.from(data as List);
  }

  Future<List<dynamic>> explore({
    String? genreId,
    String? year,
    String? studio,
    String? type,
    int page = 1,
    String sort = '',
  }) async {
    final query = <String, dynamic>{'page': page, 'sort': sort};
    if (genreId != null && genreId.isNotEmpty) query['genre_id'] = genreId;
    if (year != null && year.isNotEmpty) query['year'] = year;
    if (studio != null && studio.isNotEmpty) query['studio'] = studio;
    if (type != null && type.isNotEmpty) query['type'] = type.toUpperCase();

    final data = await _api.get(
      '/api/explore',
      query: query,
      cacheTtl: const Duration(minutes: 5),
    );
    return List<dynamic>.from(data as List);
  }

  Future<List<dynamic>> getSchedule(String day, {int page = 1}) async {
    final data = await _api.get(
      '/api/schedule',
      query: {'day': day.toUpperCase(), 'page': page},
      cacheTtl: const Duration(minutes: 10),
    );
    return List<dynamic>.from(data as List);
  }

  Future<List<dynamic>> getGenres() async {
    final data = await _api.get('/api/genres', cacheTtl: const Duration(hours: 24));
    return List<dynamic>.from(data as List);
  }

  Future<Map<String, dynamic>> getMovieDetail(String id, {bool forceRefresh = false}) async {
    final data = await _api.get(
      '/api/movie/$id',
      cacheTtl: const Duration(minutes: 30),
      forceRefresh: forceRefresh,
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<dynamic>> getEpisodes(String id, {int page = 1, bool forceRefresh = false}) async {
    final data = await _api.get(
      '/api/episodes/$id',
      query: {'page': page},
      cacheTtl: const Duration(minutes: 5),
      forceRefresh: forceRefresh,
    );
    return List<dynamic>.from(data as List);
  }

  Future<Map<String, dynamic>> getStream(String episodeId) async {
    final data = await _api.get('/api/stream/$episodeId');
    return Map<String, dynamic>.from(data as Map);
  }
}
