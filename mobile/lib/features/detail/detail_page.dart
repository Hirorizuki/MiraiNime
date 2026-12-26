import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/services/anime_repository.dart';
import '../../core/services/user_library_service.dart';
import '../../core/theme/app_theme.dart';
import '../player/player_page.dart';

class DetailPage extends StatefulWidget {
  final String movieId;

  const DetailPage({super.key, required this.movieId});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final _repo = AnimeRepository();
  final _library = UserLibraryService();

  Map<String, dynamic>? _movie;
  List<dynamic> _episodes = [];
  bool _inWatchlist = false;
  bool _isFavorite = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repo.getMovieDetail(widget.movieId),
        _repo.getEpisodes(widget.movieId),
        _library.isInWatchlist(widget.movieId),
        _library.isFavorite(widget.movieId),
      ]);
      if (!mounted) return;
      setState(() {
        _movie = results[0] as Map<String, dynamic>;
        _episodes = results[1] as List<dynamic>;
        _inWatchlist = results[2] as bool;
        _isFavorite = results[3] as bool;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openEpisode(dynamic ep) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerPage(
          movieId: widget.movieId,
          movieTitle: _movie?['title']?.toString() ?? '',
          moviePoster: _movie?['image_poster']?.toString(),
          episodeId: ep['id']?.toString() ?? '',
          episodeTitle: ep['title']?.toString() ?? 'Episode ${ep['index'] ?? ''}',
          episodeIndex: int.tryParse(ep['index']?.toString() ?? ''),
          episodes: _episodes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryLight)),
      );
    }
    if (_error != null || _movie == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(_error ?? 'Anime tidak ditemukan.')),
      );
    }

    final cover = AppConfig.resolveAssetUrl(_movie!['image_cover'] ?? _movie!['image_poster']);
    final title = _movie!['title']?.toString() ?? '';
    final synopsis = _movie!['synopsis']?.toString() ?? '';
    final poster = _movie!['image_poster']?.toString();

    return Scaffold(
      appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: cover.isEmpty
                ? Container(color: AppColors.surfaceElevated)
                : CachedNetworkImage(imageUrl: cover, fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  '${_movie!['type'] ?? ''} • ${_movie!['year'] ?? ''} • ${_movie!['status'] ?? ''}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                        ),
                        onPressed: _episodes.isEmpty ? null : () => _openEpisode(_episodes.first),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Watch Now'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border),
                      color: _isFavorite ? AppColors.danger : AppColors.textPrimary,
                      onPressed: () async {
                        await _library.toggleFavorite(movieId: widget.movieId, title: title, poster: poster);
                        setState(() => _isFavorite = !_isFavorite);
                      },
                    ),
                    IconButton.filledTonal(
                      icon: Icon(_inWatchlist ? Icons.bookmark : Icons.bookmark_border),
                      color: _inWatchlist ? AppColors.primaryLight : AppColors.textPrimary,
                      onPressed: () async {
                        await _library.toggleWatchlist(
                          movieId: widget.movieId,
                          title: title,
                          poster: poster,
                          type: _movie!['type']?.toString(),
                        );
                        setState(() => _inWatchlist = !_inWatchlist);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (synopsis.isNotEmpty)
                  Text(synopsis, style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                const SizedBox(height: 20),
                const Text('Episodes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ..._episodes.map((ep) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.surfaceElevated,
                      child: Text('${ep['index'] ?? '-'}', style: const TextStyle(color: AppColors.primaryLight)),
                    ),
                    title: Text(ep['title']?.toString() ?? 'Episode ${ep['index'] ?? ''}'),
                    trailing: const Icon(Icons.play_circle_outline_rounded),
                    onTap: () => _openEpisode(ep),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
