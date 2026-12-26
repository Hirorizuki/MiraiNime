import 'package:flutter/material.dart';
import '../../core/services/anime_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/anime_card.dart';
import '../detail/detail_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final _repo = AnimeRepository();
  final _days = const ['SENIN', 'SELASA', 'RABU', 'KAMIS', 'JUMAT', 'SABTU', 'MINGGU'];
  String _selectedDay = 'SENIN';
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await _repo.getSchedule(_selectedDay);
      if (mounted) setState(() => _items = list);
    } catch (_) {
      if (mounted) setState(() => _items = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Tayang')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final day = _days[i];
                return ChoiceChip(
                  label: Text(day),
                  selected: _selectedDay == day,
                  selectedColor: AppColors.primary,
                  onSelected: (_) {
                    setState(() => _selectedDay = day);
                    _load();
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryLight))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.56,
                    ),
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final item = _items[i];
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
      ),
    );
  }
}
