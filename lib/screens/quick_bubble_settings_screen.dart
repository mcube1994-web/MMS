import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/mms_in_app_quick_bubble.dart';

const _bubbleInk = Color(0xFFF9F7FF);
const _bubbleMuted = Color(0xFFD7D7F2);

class QuickBubbleSettingsScreen extends StatefulWidget {
  const QuickBubbleSettingsScreen({super.key});
  @override
  State<QuickBubbleSettingsScreen> createState() => _QuickBubbleSettingsScreenState();
}

class _QuickBubbleSettingsScreenState extends State<QuickBubbleSettingsScreen> {
  bool _enabled = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _enabled = prefs.getBool('mms_in_app_quick_bubble') ?? true;
      _loading = false;
    });
  }

  Future<void> _setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mms_in_app_quick_bubble', value);
    mmsQuickBubbleEnabled.value = value;
    if (mounted) setState(() => _enabled = value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: _bubbleInk,
      elevation: 0,
      title: const Text('QUICK BUBBLE', style: TextStyle(
        fontSize: 13, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(
      child: _loading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFBDA8FF)))
        : ListView(padding: const EdgeInsets.all(20), children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF454477), Color(0xFF202744)]),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.bubble_chart_rounded, color: Colors.white, size: 34),
              const SizedBox(height: 12),
              const Text('Your MMS quick launcher', style: TextStyle(
                color: _bubbleInk, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'A small translucent white bubble stays inside MMS while you move between its screens. Drag it anywhere along the screen edge, then tap it to open shortcuts.',
                style: TextStyle(color: _bubbleMuted, fontSize: 12, height: 1.55)),
              const SizedBox(height: 15),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _enabled,
                onChanged: _setEnabled,
                title: const Text('Show quick bubble', style: TextStyle(
                  color: _bubbleInk, fontWeight: FontWeight.w700, fontSize: 13)),
                subtitle: const Text('Only visible inside the MMS app',
                  style: TextStyle(color: _bubbleMuted, fontSize: 11)),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('SHORTCUTS', style: TextStyle(
            color: _bubbleMuted, letterSpacing: 1.3, fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...const [
            ('Hey Joy · Voice Assistant', Icons.mic_rounded),
            ('Online Music', Icons.music_note_rounded),
            ('Movies', Icons.movie_rounded),
            ('eBook', Icons.menu_book_rounded),
            ('Live Wallpaper', Icons.wallpaper_rounded),
            ('Local Videos', Icons.video_library_rounded),
            ('Anime', Icons.animation_rounded),
            ('Visualizer', Icons.graphic_eq_rounded),
            ('Equalizer', Icons.tune_rounded),
            ('Sound Environment', Icons.surround_sound_rounded),
            ('Mind Space', Icons.self_improvement_rounded),
            ('Library', Icons.library_music_rounded),
          ].map((item) => ListTile(
            leading: Icon(item.$2, color: const Color(0xFFD8C7FF)),
            title: Text(item.$1, style: const TextStyle(color: _bubbleInk, fontSize: 13)),
            dense: true,
          )),
          const SizedBox(height: 10),
          const Text(
            'Privacy: this launcher is part of the MMS interface. It does not draw over other apps, monitor other screens, or require Android overlay permission.',
            style: TextStyle(color: _bubbleMuted, fontSize: 11, height: 1.5)),
        ]),
    ),
  );
}
