import 'package:flutter/material.dart';

/// In-app only shortcut bubble. It never launches other installed apps and
/// never requests Android overlay permission or notification access.
class MmsInternalNavigationBubble extends StatefulWidget {
  const MmsInternalNavigationBubble({super.key, required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  State<MmsInternalNavigationBubble> createState() =>
      _MmsInternalNavigationBubbleState();
}

class _MmsInternalNavigationBubbleState
    extends State<MmsInternalNavigationBubble> {
  bool _expanded = false;

  static const _destinations = <(String, IconData, String)>[
    ('online', Icons.cloud_download_rounded, 'Online Song'),
    ('offline', Icons.library_music_rounded, 'Offline Song'),
    ('videos', Icons.video_library_rounded, 'My Videos'),
    ('movies', Icons.movie_creation_outlined, 'Movies · All Site Hub'),
    ('books', Icons.auto_stories_rounded, 'eBook / Night Radio'),
    ('player', Icons.play_circle_fill_rounded, 'Now Playing'),
    ('equalizer', Icons.tune_rounded, 'Equalizer'),
    ('visualizer', Icons.graphic_eq_rounded, 'Visualizer'),
    ('sound', Icons.surround_sound_rounded, 'Sound Environment'),
    ('voice', Icons.mic_rounded, 'Hey Joy'),
  ];

  @override
  Widget build(BuildContext context) => Positioned(
        right: 12,
        bottom: 156,
        child: SafeArea(
          top: false,
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (_expanded)
                  Container(
                    width: 236,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .58,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xF21A1D35),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'MMS NAVIGATION',
                                  style: TextStyle(
                                    color: Color(0xFFB9C7FF),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.3,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Close MMS navigation',
                                onPressed: () => setState(() => _expanded = false),
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white70, size: 19),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: _destinations.map((item) {
                                return ListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 9),
                                  leading: Icon(item.$2,
                                      color: const Color(0xFF9FEAFF), size: 20),
                                  title: Text(
                                    item.$3,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white54,
                                    size: 18,
                                  ),
                                  onTap: () {
                                    setState(() => _expanded = false);
                                    widget.onSelect(item.$1);
                                  },
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Semantics(
                  button: true,
                  label: _expanded
                      ? 'Close MMS navigation bubble'
                      : 'Open MMS internal navigation',
                  child: GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                            color: const Color(0xFF9FEAFF), width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 16,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.apps_rounded,
                            color: Color(0xFF282744), size: 27),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
