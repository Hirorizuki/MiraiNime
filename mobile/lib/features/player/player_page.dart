import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../core/services/anime_repository.dart';
import '../../core/services/user_library_service.dart';
import '../../core/theme/app_theme.dart';

class PlayerPage extends StatefulWidget {
  final String movieId;
  final String movieTitle;
  final String? moviePoster;
  final String episodeId;
  final String episodeTitle;
  final int? episodeIndex;
  final List<dynamic> episodes;
  final int startAtSeconds;

  const PlayerPage({
    super.key,
    required this.movieId,
    required this.movieTitle,
    this.moviePoster,
    required this.episodeId,
    required this.episodeTitle,
    this.episodeIndex,
    required this.episodes,
    this.startAtSeconds = 0,
  });

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  final _repo = AnimeRepository();
  final _library = UserLibraryService();

  VideoPlayerController? _controller;
  List<Map<String, dynamic>> _servers = [];
  String _currentQuality = '720p';
  double _speed = 1.0;
  bool _loading = true;
  String? _error;
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  Future<void> _initStream() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await _library.getSettings();
      final preferred = settings['default_quality']?.toString() ?? '720p';
      final data = await _repo.getStream(widget.episodeId);
      final list = List<Map<String, dynamic>>.from(
        (data['server'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
      );

      if (list.isEmpty) {
        setState(() => _error = 'Server video tidak tersedia.');
        return;
      }

      _servers = list;
      final selected = list.firstWhere(
        (s) => (s['quality']?.toString() ?? '').toLowerCase() == preferred.toLowerCase(),
        orElse: () => list.first,
      );
      _currentQuality = selected['quality']?.toString() ?? 'Auto';
      await _loadVideo(selected['link']?.toString() ?? '', startAt: widget.startAtSeconds);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadVideo(String url, {int startAt = 0}) async {
    final old = _controller;
    _controller = null;
    await old?.dispose();

    final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
    await ctrl.initialize();
    await ctrl.setPlaybackSpeed(_speed);
    if (startAt > 0 && startAt < ctrl.value.duration.inSeconds) {
      await ctrl.seekTo(Duration(seconds: startAt));
    }
    await ctrl.play();

    ctrl.addListener(() {
      if (mounted) setState(() {});
    });

    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(seconds: 10), (_) => _saveProgress());

    if (mounted) setState(() => _controller = ctrl);
  }

  Future<void> _saveProgress() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    await _library.saveProgress(
      movieId: widget.movieId,
      episodeId: widget.episodeId,
      episodeIndex: widget.episodeIndex,
      title: widget.movieTitle,
      poster: widget.moviePoster,
      positionSeconds: ctrl.value.position.inSeconds,
      durationSeconds: ctrl.value.duration.inSeconds,
    );
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inHours > 0 ? '${d.inHours}:' : ''}$m:$s';
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _saveProgress();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;

    return Scaffold(
      appBar: AppBar(title: Text(widget.episodeTitle, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryLight))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.textSecondary)))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (ctrl != null && ctrl.value.isInitialized)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: AspectRatio(
                          aspectRatio: ctrl.value.aspectRatio,
                          child: VideoPlayer(ctrl),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (ctrl != null && ctrl.value.isInitialized) ...[
                      VideoProgressIndicator(
                        ctrl,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: AppColors.primaryLight,
                          bufferedColor: AppColors.surfaceElevated,
                          backgroundColor: AppColors.surface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_format(ctrl.value.position), style: const TextStyle(fontSize: 12)),
                          Text(_format(ctrl.value.duration), style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.replay_10_rounded, size: 32),
                            onPressed: () {
                              final target = ctrl.value.position - const Duration(seconds: 10);
                              ctrl.seekTo(target < Duration.zero ? Duration.zero : target);
                            },
                          ),
                          IconButton(
                            icon: Icon(
                              ctrl.value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                              size: 52,
                              color: AppColors.primaryLight,
                            ),
                            onPressed: () => ctrl.value.isPlaying ? ctrl.pause() : ctrl.play(),
                          ),
                          IconButton(
                            icon: const Icon(Icons.forward_10_rounded, size: 32),
                            onPressed: () {
                              final target = ctrl.value.position + const Duration(seconds: 10);
                              ctrl.seekTo(target > ctrl.value.duration ? ctrl.value.duration : target);
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Quality', style: TextStyle(fontWeight: FontWeight.w600)),
                        DropdownButton<String>(
                          value: _currentQuality,
                          dropdownColor: AppColors.surfaceElevated,
                          items: _servers
                              .map((s) {
                                final q = s['quality']?.toString() ?? 'Auto';
                                return DropdownMenuItem(value: q, child: Text(q));
                              })
                              .toList(),
                          onChanged: (q) async {
                            if (q == null) return;
                            final target = _servers.firstWhere((s) => s['quality']?.toString() == q);
                            final pos = _controller?.value.position.inSeconds ?? 0;
                            setState(() => _currentQuality = q);
                            await _loadVideo(target['link']?.toString() ?? '', startAt: pos);
                          },
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Speed', style: TextStyle(fontWeight: FontWeight.w600)),
                        DropdownButton<double>(
                          value: _speed,
                          dropdownColor: AppColors.surfaceElevated,
                          items: const [0.75, 1.0, 1.25, 1.5, 2.0]
                              .map((v) => DropdownMenuItem(value: v, child: Text('${v}x')))
                              .toList(),
                          onChanged: (v) async {
                            if (v == null) return;
                            setState(() => _speed = v);
                            await _controller?.setPlaybackSpeed(v);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}
