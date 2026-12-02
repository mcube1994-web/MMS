import 'package:flutter/material.dart';
import '../online_music/online_music_page.dart';
import '../offline_music/offline_music_page.dart';
import '../weather/live_weather_backdrop.dart';
import '../assistant/hey_joy_button.dart';
import '../equalizer/equalizer_page.dart';
import '../visualizer/visualizer_page.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final period = hour < 5 ? 'MIDNIGHT' : hour < 11 ? 'MORNING' : hour < 14
        ? 'NOON' : hour < 17 ? 'AFTERNOON' : hour < 20 ? 'EVENING' : 'NIGHT';

    return Scaffold(
      backgroundColor: const Color(0xFF080F1D),
      drawer: Drawer(
        backgroundColor: const Color(0xFF101B2B),
        child: SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
          const Text('MMS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 3)),
          const SizedBox(height: 4),
          const Text('YOUR MUSIC · MOVIE · STORY SPACE', style: TextStyle(fontSize: 9, letterSpacing: 1.4, color: Colors.white60)),
          const Divider(height: 32),
          _MenuEntry(icon: Icons.blur_circular_rounded, label: 'Visualizer', onTap: () => _open(context, const VisualizerPage())),
          _MenuEntry(icon: Icons.equalizer_rounded, label: 'Equalizer', onTap: () => _open(context, const EqualizerPage())),
          const _MenuEntry(icon: Icons.auto_stories_rounded, label: 'Mind Space', enabled: false),
          const _MenuEntry(icon: Icons.nightlight_round, label: 'Late Night Radio', enabled: false),
          const _MenuEntry(icon: Icons.video_library_rounded, label: 'Movies & Shows', enabled: false),
          const _MenuEntry(icon: Icons.animation_rounded, label: 'Anime & Manga', enabled: false),
          const _MenuEntry(icon: Icons.settings_rounded, label: 'Settings', enabled: false),
          const SizedBox(height: 18),
          const Text('Unavailable destinations remain disabled until their real screens are implemented.', style: TextStyle(color: Colors.white54, fontSize: 11)),
        ])),
      ),
      body: LiveWeatherBackdrop(
        child: SafeArea(child: Builder(builder: (pageContext) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Row(children: [
              Builder(builder: (context) => IconButton(
                tooltip: 'Open navigation',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded, color: Colors.white),
              )),
              const SizedBox(width: 5),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('MMS', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 3)),
                Text('YOUR MUSIC, MOVIES & STORIES', style: TextStyle(fontSize: 9, letterSpacing: 1.5, color: Color(0xFFB9D9ED))),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(period, style: const TextStyle(fontSize: 9, letterSpacing: 1.5, color: Color(0xFFE7CB93), fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(TimeOfDay.now().format(pageContext), style: const TextStyle(fontSize: 12, color: Colors.white70)),
              ]),
            ]),
          ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 26),
            child: Text('ENTER YOUR UNIVERSE', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, letterSpacing: 3, color: Colors.white70, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: AspectRatio(
              aspectRatio: .94,
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.05,
                children: [
                  _Gateway(title: 'ONLINE SONG', subtitle: 'Discover & listen', icon: Icons.language_rounded,
                    accent: const Color(0xFF8BD5F5), onTap: () => _open(pageContext, const OnlineMusicPage())),
                  _Gateway(title: 'OFFLINE SONG', subtitle: 'Your device library', icon: Icons.library_music_rounded,
                    accent: const Color(0xFFD7B6FF), onTap: () => _open(pageContext, const OfflineMusicPage())),
                  const _Gateway(title: 'EBOOK', subtitle: 'Library in progress', icon: Icons.menu_book_rounded,
                    accent: Color(0xFFE7CB93), enabled: false),
                  const _Gateway(title: 'MOVIE', subtitle: 'Player in progress', icon: Icons.movie_creation_outlined,
                    accent: Color(0xFF8BD9C2), enabled: false),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            child: Text('A quiet place for sound, stories and cinema', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.white54, letterSpacing: .5)),
          ),
          const Spacer(),
          const SizedBox(height: 16),
        ]))),
      ),
      floatingActionButton: const HeyJoyButton(),
    );
  }

  static void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

class _Gateway extends StatelessWidget {
  const _Gateway({required this.title, required this.subtitle, required this.icon,
    required this.accent, this.onTap, this.enabled = true});
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : .68,
    child: Material(
      color: const Color(0x8F172638),
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(25),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: accent.withValues(alpha: .48), width: 1.1),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [accent.withValues(alpha: .17), const Color(0x33101A2B), const Color(0x66101A2B)]),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: .08), blurRadius: 22, spreadRadius: 1)],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 48, height: 48,
              decoration: BoxDecoration(color: accent.withValues(alpha: .15), borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accent.withValues(alpha: .42))),
              child: Icon(icon, color: accent, size: 25)),
            const Spacer(),
            Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 1.15, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: Colors.white70)),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight,
              child: Icon(enabled ? Icons.arrow_forward_rounded : Icons.lock_clock_rounded, color: accent, size: 17)),
          ]),
        ),
      ),
    ),
  );
}

class _MenuEntry extends StatelessWidget {
  const _MenuEntry({required this.icon, required this.label, this.onTap, this.enabled = true});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  @override
  Widget build(BuildContext context) => ListTile(
    enabled: enabled,
    leading: Icon(icon, color: enabled ? const Color(0xFFE7CB93) : Colors.white38),
    title: Text(label, style: TextStyle(color: enabled ? Colors.white : Colors.white38)),
    trailing: enabled ? const Icon(Icons.chevron_right_rounded) : const Text('SOON', style: TextStyle(fontSize: 9, color: Colors.white38)),
    onTap: enabled ? () { Navigator.pop(context); onTap?.call(); } : null,
  );
}
