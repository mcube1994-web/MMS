import 'package:flutter/material.dart';

import '../audio/cube_playback_bridge.dart';
import '../theme/cube_theme.dart';

class CubeNowPlayingBar extends StatefulWidget {
  const CubeNowPlayingBar({super.key});

  @override
  State<CubeNowPlayingBar> createState() => _CubeNowPlayingBarState();
}

class _CubeNowPlayingBarState extends State<CubeNowPlayingBar> {
  final CubePlaybackBridge _playback = CubePlaybackBridge();
  late final Stream<CubePlaybackState> _states;

  @override
  void initState() {
    super.initState();
    _states = _playback.playbackState;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CubePlaybackState>(
      stream: _states,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final hasTrack = state != null && state.title.isNotEmpty;
        final enabled = hasTrack && snapshot.connectionState == ConnectionState.active;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            color: CubeColors.surface.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: CubeColors.violet.withValues(alpha: 0.18),
                ),
                child: const Icon(Icons.music_note_rounded,
                    color: CubeColors.cyan),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasTrack ? (state?.title ?? '') : 'Nothing playing',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CubeColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasTrack
                          ? (state.isPlaying ? 'NOW PLAYING' : 'PAUSED')
                          : 'Your Cube player will appear here',
                      style: const TextStyle(
                        color: CubeColors.muted,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Previous',
                onPressed: enabled ? _playback.previous : null,
                icon: const Icon(Icons.skip_previous_rounded),
                color: CubeColors.text,
                disabledColor: CubeColors.muted.withValues(alpha: 0.35),
              ),
              IconButton(
                tooltip: state?.isPlaying == true ? 'Pause' : 'Play',
                onPressed: enabled
                    ? () => state?.isPlaying == true
                        ? _playback.pause()
                        : _playback.resume()
                    : null,
                icon: Icon(state?.isPlaying == true
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded),
                color: CubeColors.cyan,
                iconSize: 30,
                disabledColor: CubeColors.muted.withValues(alpha: 0.35),
              ),
              IconButton(
                tooltip: 'Next',
                onPressed: enabled ? _playback.next : null,
                icon: const Icon(Icons.skip_next_rounded),
                color: CubeColors.text,
                disabledColor: CubeColors.muted.withValues(alpha: 0.35),
              ),
            ],
          ),
        );
      },
    );
  }
}
