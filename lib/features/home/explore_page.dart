import 'package:flutter/material.dart';
import '../online_music/online_music_page.dart';
import '../offline_music/offline_music_page.dart';
import '../weather/live_weather_backdrop.dart';
import '../assistant/hey_joy_button.dart';
import '../equalizer/equalizer_page.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final isMorning = hour >= 5 && hour < 11;
    final isDay = hour >= 11 && hour < 17;
    final isEvening = hour >= 17 && hour < 20;
    final colors = isMorning
        ? const [Color(0xFF193B58), Color(0xFF315C78), Color(0xFF171D37)]
        : isDay
            ? const [Color(0xFF12324A), Color(0xFF244C65), Color(0xFF171D37)]
            : isEvening
                ? const [Color(0xFF392C4C), Color(0xFF1A3450), Color(0xFF090F20)]
                : const [Color(0xFF080F20), Color(0xFF151B38), Color(0xFF090D19)];
    final period = isMorning ? 'MORNING' : isDay ? 'DAYTIME' : isEvening ? 'EVENING' : 'NIGHT';

    final sections = <_ExploreItem>[
      _ExploreItem('Online Music', 'Discover songs and artists online', Icons.language_rounded, const Color(0xFF8BD5F5), const OnlineMusicPage()),
      _ExploreItem('Offline Music', 'Play music stored on this device', Icons.library_music_rounded, const Color(0xFFD7B6FF), const OfflineMusicPage()),
      _ExploreItem('E-books', 'Read and continue your books', Icons.menu_book_rounded, const Color(0xFFE7CB93)),
      _ExploreItem('Visualization', 'Explore audio-reactive visual worlds', Icons.blur_circular_rounded, const Color(0xFF8BC8FF)),
      _ExploreItem('EQ', 'Real audio equalizer controls', Icons.equalizer_rounded, const Color(0xFFB8A5FF), const EqualizerPage()),
      _ExploreItem('Offline Movies', 'Watch videos stored on your device', Icons.movie_creation_outlined, const Color(0xFFE7B88C)),
      _ExploreItem('Online Movies', 'Explore online movie sources', Icons.live_tv_rounded, const Color(0xFF8BD9C2)),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF080F1D),
      body: LiveWeatherBackdrop(child: SafeArea(child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 17, 20, 17),
            child: Row(children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: const Color(0x332A4965),
                  border: Border.all(color: const Color(0x6698C9E8)),
                ),
                child: const Icon(Icons.graphic_eq_rounded, color: Color(0xFFE7CB93), size: 27),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('MMS', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: 2.2)),
                SizedBox(height: 2),
                Text('MUSIC  •  MOVIE  •  STORY', style: TextStyle(fontSize: 9, letterSpacing: 1.7, color: Color(0xFFB9D9ED))),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(period, style: const TextStyle(fontSize: 9, letterSpacing: 1.8, color: Color(0xFFE7CB93), fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(TimeOfDay.now().format(context), style: const TextStyle(fontSize: 12, color: Colors.white70)),
              ]),
            ]),
          ),
          Expanded(child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 3, 18, 24),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 2, 4, 13),
                child: Text('EXPLORE', style: TextStyle(fontSize: 11, letterSpacing: 2.5, color: Color(0xFFB9D9ED), fontWeight: FontWeight.w800)),
              ),
              ...sections.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: _ExploreTile(item: item),
              )),
              const SizedBox(height: 8),
              const Center(child: Text('Your entertainment universe', style: TextStyle(fontSize: 10, color: Colors.white38, letterSpacing: .8))),
            ],
          )),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(
              color: Color(0xAA080D18),
              border: Border(top: BorderSide(color: Color(0x335D7C99))),
            ),
            child: const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _BottomItem(icon: Icons.explore_rounded, label: 'Explore', selected: true),
              _BottomItem(icon: Icons.search_rounded, label: 'Search'),
              _BottomItem(icon: Icons.bookmark_border_rounded, label: 'Library'),
            ]),
          ),
        ]))),
      floatingActionButton: const HeyJoyButton(),
    );
  }
}

class _ExploreItem {
  const _ExploreItem(this.title, this.subtitle, this.icon, this.color, [this.page]);
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget? page;
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({required this.item});
  final _ExploreItem item;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xA8172638),
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: () {
        if (item.page != null) {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => item.page!));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${item.title} is being prepared for a later build.')),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0x446F96B7)),
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: item.color.withValues(alpha: .3)),
            ),
            child: Icon(item.icon, color: item.color, size: 25),
          ),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: Colors.white60)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 25),
        ]),
      ),
    ),
  );
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({required this.icon, required this.label, this.selected = false});
  final IconData icon;
  final String label;
  final bool selected;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, color: selected ? const Color(0xFFE7CB93) : Colors.white60, size: 22),
    const SizedBox(height: 4),
    Text(label, style: TextStyle(fontSize: 10, color: selected ? Colors.white : Colors.white60)),
  ]);
}
