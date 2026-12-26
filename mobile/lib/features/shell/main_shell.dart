import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_controller.dart';
import '../home/home_page.dart';
import '../search/search_page.dart';
import '../library/library_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _auth = AuthController();

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    final pages = [
      const HomePage(),
      const SearchPage(),
      const LibraryPage(),
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              user?.email ?? 'Pengguna MiraiNime',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _auth.signOut(),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              child: const Text('Logout', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search_rounded), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.video_library_rounded), label: 'Library'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
