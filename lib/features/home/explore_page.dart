import 'package:flutter/material.dart';
import '../online_music/online_music_page.dart';
import '../offline_music/offline_music_page.dart';
import '../assistant/hey_joy_button.dart';
import '../equalizer/equalizer_page.dart';
import '../visualizer/visualizer_page.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _unavailable(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature is not available yet. It will be enabled when its real catalogue and player are ready.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = <_ExploreItem>[
      _ExploreItem(number: '01', title: 'Online Music', subtitle: 'Discover songs and preview samples', icon: Icons.language_rounded, colors: const [Color(0xFF55B9F2), Color(0xFF3265A7)], onTap: () => _open(context, const OnlineMusicPage())),
      _ExploreItem(number: '02', title: 'Offline Music', subtitle: 'Play music stored on your device', icon: Icons.library_music_rounded, colors: const [Color(0xFFB98BFF), Color(0xFF654E9E)], onTap: () => _open(context, const OfflineMusicPage())),
      _ExploreItem(number: '03', title: 'E-books', subtitle: 'Read and continue your saved books', icon: Icons.menu_book_rounded, colors: const [Color(0xFFE6BD76), Color(0xFF9B7042)], onTap: () => _unavailable(context, 'E-books'), available: false),
      _ExploreItem(number: '04', title: 'Visualization', subtitle: 'Audio-reactive visual worlds', icon: Icons.blur_circular_rounded, colors: const [Color(0xFF54D9D0), Color(0xFF327F9B)], onTap: () => _open(context, const VisualizerPage())),
      _ExploreItem(number: '05', title: 'Equalizer', subtitle: 'Tune your device audio output', icon: Icons.equalizer_rounded, colors: const [Color(0xFFFF9A78), Color(0xFFAD5268)], onTap: () => _open(context, const EqualizerPage())),
      _ExploreItem(number: '06', title: 'Offline Movies', subtitle: 'Play compatible videos on your device', icon: Icons.movie_creation_rounded, colors: const [Color(0xFF8EAAFF), Color(0xFF555A9B)], onTap: () => _unavailable(context, 'Offline Movies'), available: false),
      _ExploreItem(number: '07', title: 'Online Movies', subtitle: 'Browse supported online movie sources', icon: Icons.live_tv_rounded, colors: const [Color(0xFFFF8EB2), Color(0xFF9C4F82)], onTap: () => _unavailable(context, 'Online Movies'), available: false),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Explore', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800, letterSpacing: -.7)),
                      SizedBox(height: 4),
                      Text('MUSIC · STORIES · CINEMA', style: TextStyle(fontSize: 9, letterSpacing: 2, color: Color(0xFFB9D9ED), fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Search music',
                    onPressed: () => _open(context, const OnlineMusicPage()),
                    icon: const Icon(Icons.search_rounded, size: 25),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 11),
                itemBuilder: (context, index) => _ExploreTile(item: items[index]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const HeyJoyButton(),
      bottomNavigationBar: NavigationBar(
        height: 66,
        backgroundColor: const Color(0xCC101B2B),
        indicatorColor: const Color(0x334DA9DB),
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else if (index == 2) {
            _open(context, const OnlineMusicPage());
          } else if (index == 3) {
            _open(context, const OfflineMusicPage());
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore_rounded), label: 'Explore'),
          NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.bookmark_border_rounded), selectedIcon: Icon(Icons.bookmark_rounded), label: 'Library'),
        ],
      ),
    );
  }
}

class _ExploreItem {
  const _ExploreItem({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.available = true,
  });

  final String number;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final bool available;
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({required this.item});
  final _ExploreItem item;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: item.available ? 1 : .62,
      child: Material(
        color: const Color(0xBDF7F9FC),
        borderRadius: BorderRadius.circular(23),
        child: InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(23),
          child: Container(
            constraints: const BoxConstraints(minHeight: 91),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: Colors.white.withValues(alpha: .78), width: 1.1),
              boxShadow: const [BoxShadow(color: Color(0x180B1D32), blurRadius: 16, offset: Offset(0, 5))],
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: item.colors),
                    boxShadow: [BoxShadow(color: item.colors.first.withValues(alpha: .28), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Icon(item.icon, color: Colors.white, size: 29),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF182434), fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF637184), fontSize: 11, height: 1.25)),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(item.number, style: const TextStyle(color: Color(0xFF8B96A5), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
                const SizedBox(width: 5),
                Icon(item.available ? Icons.chevron_right_rounded : Icons.lock_outline_rounded, color: const Color(0xFF66778B), size: 21),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
