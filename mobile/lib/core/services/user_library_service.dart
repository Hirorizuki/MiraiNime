import 'package:supabase_flutter/supabase_flutter.dart';

class UserLibraryService {
  final SupabaseClient _db = Supabase.instance.client;

  String? get _uid => _db.auth.currentUser?.id;

  // --- Watchlist ---
  Future<List<Map<String, dynamic>>> getWatchlist() async {
    if (_uid == null) return [];
    final rows = await _db
        .from('watchlist')
        .select()
        .eq('user_id', _uid!)
        .order('added_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<bool> isInWatchlist(String movieId) async {
    if (_uid == null) return false;
    final row = await _db
        .from('watchlist')
        .select('id')
        .eq('user_id', _uid!)
        .eq('movie_id', movieId)
        .maybeSingle();
    return row != null;
  }

  Future<void> toggleWatchlist({
    required String movieId,
    required String title,
    String? poster,
    String? type,
  }) async {
    if (_uid == null) return;
    final exists = await isInWatchlist(movieId);
    if (exists) {
      await _db.from('watchlist').delete().eq('user_id', _uid!).eq('movie_id', movieId);
    } else {
      await _db.from('watchlist').upsert({
        'user_id': _uid!,
        'movie_id': movieId,
        'title': title,
        'poster': poster,
        'type': type,
      }, onConflict: 'user_id,movie_id');
    }
  }

  // --- Favorites ---
  Future<List<Map<String, dynamic>>> getFavorites() async {
    if (_uid == null) return [];
    final rows = await _db
        .from('favorites')
        .select()
        .eq('user_id', _uid!)
        .order('added_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<bool> isFavorite(String movieId) async {
    if (_uid == null) return false;
    final row = await _db
        .from('favorites')
        .select('id')
        .eq('user_id', _uid!)
        .eq('movie_id', movieId)
        .maybeSingle();
    return row != null;
  }

  Future<void> toggleFavorite({
    required String movieId,
    required String title,
    String? poster,
  }) async {
    if (_uid == null) return;
    final exists = await isFavorite(movieId);
    if (exists) {
      await _db.from('favorites').delete().eq('user_id', _uid!).eq('movie_id', movieId);
    } else {
      await _db.from('favorites').upsert({
        'user_id': _uid!,
        'movie_id': movieId,
        'title': title,
        'poster': poster,
      }, onConflict: 'user_id,movie_id');
    }
  }

  // --- Watch History (Resume Watching) ---
  Future<List<Map<String, dynamic>>> getHistory() async {
    if (_uid == null) return [];
    final rows = await _db
        .from('watch_history')
        .select()
        .eq('user_id', _uid!)
        .order('updated_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> saveProgress({
    required String movieId,
    required String episodeId,
    int? episodeIndex,
    required String title,
    String? poster,
    required int positionSeconds,
    required int durationSeconds,
  }) async {
    if (_uid == null) return;
    await _db.from('watch_history').upsert({
      'user_id': _uid!,
      'movie_id': movieId,
      'episode_id': episodeId,
      'episode_index': episodeIndex,
      'title': title,
      'poster': poster,
      'position_seconds': positionSeconds,
      'duration_seconds': durationSeconds,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id,episode_id');
  }

  // --- User Settings ---
  Future<Map<String, dynamic>> getSettings() async {
    if (_uid == null) {
      return {'default_quality': '720p', 'auto_next': true, 'data_saver': false};
    }
    final row = await _db
        .from('user_settings')
        .select()
        .eq('user_id', _uid!)
        .maybeSingle();
    return row ?? {'default_quality': '720p', 'auto_next': true, 'data_saver': false};
  }

  Future<void> updateSettings({
    String? defaultQuality,
    bool? autoNext,
    bool? dataSaver,
  }) async {
    if (_uid == null) return;
    final payload = <String, dynamic>{'user_id': _uid!};
    if (defaultQuality != null) payload['default_quality'] = defaultQuality;
    if (autoNext != null) payload['auto_next'] = autoNext;
    if (dataSaver != null) payload['data_saver'] = dataSaver;
    await _db.from('user_settings').upsert(payload, onConflict: 'user_id');
  }
}
