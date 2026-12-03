import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<bool> mmsQuickBubbleEnabled = ValueNotifier<bool>(true);

/// A small translucent launcher that exists only inside the MMS interface.
/// It never draws over other apps and requires no Android overlay permission.
class MmsInAppQuickBubble extends StatefulWidget {
  const MmsInAppQuickBubble({super.key, required this.onOpen});
  final ValueChanged<String> onOpen;

  @override
  State<MmsInAppQuickBubble> createState() => _MmsInAppQuickBubbleState();
}

class _MmsInAppQuickBubbleState extends State<MmsInAppQuickBubble> {
  Offset _offset = const Offset(0, 0);
  bool _expanded = false;
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    mmsQuickBubbleEnabled.addListener(_syncEnabled);
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      final dx = prefs.getDouble('mms_in_app_quick_bubble.dx');
      final dy = prefs.getDouble('mms_in_app_quick_bubble.dy');
      setState(() {
        _enabled = prefs.getBool('mms_in_app_quick_bubble') ?? true;
        mmsQuickBubbleEnabled.value = _enabled;
        if (dx != null && dy != null) _offset = Offset(dx, dy);
      });
    });
  }

  void _syncEnabled() {
    if (mounted && _enabled != mmsQuickBubbleEnabled.value) {
      setState(() => _enabled = mmsQuickBubbleEnabled.value);
    }
  }

  @override
  void dispose() {
    mmsQuickBubbleEnabled.removeListener(_syncEnabled);
    super.dispose();
  }

  static const _actions = <(String, IconData, String)>[
    ('Voice · Hey Joy', Icons.mic_rounded, 'voice'),
    ('Music', Icons.music_note_rounded, 'music'),
    ('Movies', Icons.movie_rounded, 'movies'),
    ('eBook', Icons.menu_book_rounded, 'ebook'),
    ('Wallpaper', Icons.wallpaper_rounded, 'wallpaper'),
    ('Local Videos', Icons.video_library_rounded, 'videos'),
    ('Anime', Icons.animation_rounded, 'anime'),
    ('Visualizer', Icons.graphic_eq_rounded, 'visualizer'),
    ('Equalizer', Icons.tune_rounded, 'equalizer'),
    ('Sound', Icons.surround_sound_rounded, 'sound'),
    ('Mind Space', Icons.self_improvement_rounded, 'mind'),
    ('Library', Icons.library_music_rounded, 'library'),
  ];

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const SizedBox.shrink();
    final size = MediaQuery.sizeOf(context);
    const bubbleSize = 48.0;
    final left = _offset.dx == 0
        ? size.width - bubbleSize - 10
        : _offset.dx.clamp(8.0, size.width - bubbleSize - 8);
    final top = _offset.dy == 0
        ? size.height * .58
        : _offset.dy.clamp(90.0, size.height - bubbleSize - 100);
    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _offset = Offset(
              (left + details.delta.dx).clamp(8.0, size.width - bubbleSize - 8),
              (top + details.delta.dy).clamp(90.0, size.height - bubbleSize - 100),
            );
          });
        },
        onPanEnd: (_) async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble('mms_in_app_quick_bubble.dx', _offset.dx);
          await prefs.setDouble('mms_in_app_quick_bubble.dy', _offset.dy);
        },
        child: Material(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_expanded)
                Container(
                  width: 190,
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xEE171A32),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                    boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 22, offset: Offset(0, 8))],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _actions.map((action) => ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      leading: Icon(action.$2, color: const Color(0xFFD8CCFF), size: 19),
                      title: Text(action.$1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                      onTap: () {
                        setState(() => _expanded = false);
                        widget.onOpen(action.$3);
                      },
                    )).toList(),
                  ),
                ),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Container(
                  width: bubbleSize,
                  height: bubbleSize,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.78),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 5))],
                  ),
                  child: Icon(_expanded ? Icons.close_rounded : Icons.apps_rounded,
                    color: const Color(0xFF29243F), size: 23),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
