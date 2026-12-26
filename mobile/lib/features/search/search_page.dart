import 'package:flutter/material.dart';
import '../../core/services/anime_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/anime_card.dart';
import '../detail/detail_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _repo = AnimeRepository();
  final _controller = TextEditingController();
  final _types = const ['SERIES', 'MOVIE', 'ONA', 'OVA', 'SPECIAL'];

  List<dynamic> _genres = [];
  List<dynamic> _results = [];
  String? _selectedGenreId;
  String? _selectedType;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadGenres();
    _runSearch();
  }

  Future<void> _loadGenres() async {
    try {
      final list = await _repo.getGenres();
      if (mounted) setState(() => _genres = list);
    } catch (_) {}
  }

  Future<void> _runSearch() async {
    setState(() => _loading = true);
    try {
      List<dynamic> data;
      final q = _controller.text.trim();
      if (q.isNotEmpty) {
        data = await _repo.search(q);
      } else if (_selectedGenreId != null || _selectedType != null) {
        data = await _repo.explore(genreId: _selectedGenreId, type: _selectedType);
      } else {
        data = await _repo.search('', sort: 'views');
      }
      if (mounted) setState(() => _results = data);
    } catch (_) {
      if (mounted) setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _runSearch(),
            decoration: InputDecoration(
              hintText: 'Cari anime...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: _runSearch,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _types.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final t = _types[i];
              final active = _selectedType == t;
              return ChoiceChip(
                label: Text(t),
                selected: active,
                selectedColor: AppColors.primary,
                onSelected: (_) {
                  setState(() {
                    _selectedType = active ? null : t;
                    _selectedGenreId = null;
                    _controller.clear();
                  });
                  _runSearch();
                },
              );
            },
          ),
        ),
        if (_genres.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: _genres.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final g = _genres[i];
                final id = g['id']?.toString() ?? '';
                final active = _selectedGenreId == id;
                return ChoiceChip(
                  label: Text(g['name']?.toString() ?? ''),
                  selected: active,
                  selectedColor: AppColors.primary,
                  onSelected: (_) {
                    setState(() {
                      _selectedGenreId = active ? null : id;
                      _selectedType = null;
                      _controller.clear();
                    });
                    _runSearch();
                  },
                );
              },
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryLight))
              : _results.isEmpty
                  ? const Center(child: Text('Anime tidak ditemukan.', style: TextStyle(color: AppColors.textSecondary)))
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.56,
                      ),
                      itemCount: _results.length,
                      itemBuilder: (_, i) {
                        final item = _results[i];
                        return AnimeCard(
                          title: item['title']?.toString() ?? '',
                          imagePath: item['image_poster']?.toString(),
                          onTap: () {
                            final id = item['id']?.toString() ?? '';
                            if (id.isEmpty) return;
                            Navigator.push(context, MaterialPageRoute(builder: (_) => DetailPage(movieId: id)));
                          },
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
