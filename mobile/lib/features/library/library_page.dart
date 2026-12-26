import 'package:flutter/material.dart';
import '../../core/services/user_library_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/anime_card.dart';
import '../detail/detail_page.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _library = UserLibraryService();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            indicatorColor: AppColors.primaryLight,
            labelColor: AppColors.primaryLight,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(text: 'Watchlist'),
              Tab(text: 'History'),
              Tab(text: 'Favorite'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _LibraryGrid(loader: _library.getWatchlist),
                _LibraryGrid(loader: _library.getHistory),
                _LibraryGrid(loader: _library.getFavorites),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryGrid extends StatelessWidget {
  final Future<List<Map<String, dynamic>>> Function() loader;

  const _LibraryGrid({required this.loader});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: loader(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryLight));
        }
        final items = snap.data ?? [];
        if (items.isEmpty) {
          return const Center(
            child: Text('Belum ada data.', style: TextStyle(color: AppColors.textSecondary)),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: 0.56,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final item = items[i];
            return AnimeCard(
              title: item['title']?.toString() ?? '',
              imagePath: item['poster']?.toString(),
              subtitle: item['episode_index'] != null ? 'Ep. ${item['episode_index']}' : null,
              onTap: () {
                final id = item['movie_id']?.toString() ?? '';
                if (id.isEmpty) return;
                Navigator.push(context, MaterialPageRoute(builder: (_) => DetailPage(movieId: id)));
              },
            );
          },
        );
      },
    );
  }
}
