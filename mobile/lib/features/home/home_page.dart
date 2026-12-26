import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/services/anime_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/anime_card.dart';
import '../detail/detail_page.dart';
import '../schedule/schedule_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _repo = AnimeRepository();
  Map<String, dynamic>? _home;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.getHome(limit: 12, forceRefresh: refresh);
      if (mounted) setState(() => _home = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openDetail(dynamic item) {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => DetailPage(movieId: id)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _home == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primaryLight));
    }
    if (_error != null && _home == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () => _load(refresh: true), child: const Text('Coba Lagi')),
          ],
        ),
      );
    }

    final hot = List<dynamic>.from(_home?['hot'] ?? []);
    final latest = List<dynamic>.from(_home?['update'] ?? []);
    final popular = List<dynamic>.from(_home?['popular'] ?? []);
    final newList = List<dynamic>.from(_home?['new'] ?? []);
    final random = List<dynamic>.from(_home?['random'] ?? []);
    final hero = hot.isNotEmpty ? hot.first : null;

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      color: AppColors.primaryLight,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                const Text(
                  'MiraiNime',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryLight),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Jadwal Tayang',
                  icon: const Icon(Icons.calendar_month_rounded),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SchedulePage()));
                  },
                ),
              ],
            ),
          ),
          if (hero != null) _buildHeroBanner(hero),
          const SizedBox(height: 20),
          _buildSection('Update Terbaru', latest),
          _buildSection('Hot Anime', hot),
          _buildSection('Populer', popular),
          _buildSection('Rilis Baru', newList),
          _buildSection('Rekomendasi Acak', random),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(dynamic hero) {
    final cover = AppConfig.resolveAssetUrl(hero['image_cover'] ?? hero['image_poster']);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => _openDetail(hero),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cover.isNotEmpty)
                  CachedNetworkImage(imageUrl: cover, fit: BoxFit.cover)
                else
                  Container(color: AppColors.surfaceElevated),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, Color(0xE60B0A12)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hero['title']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white),
                            SizedBox(width: 4),
                            Text('Watch Now', style: TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<dynamic> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final item = items[i];
              return AnimeCard(
                title: item['title']?.toString() ?? '',
                imagePath: item['image_poster']?.toString() ?? item['image_cover']?.toString(),
                subtitle: item['year']?.toString() ?? item['type']?.toString(),
                onTap: () => _openDetail(item),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
