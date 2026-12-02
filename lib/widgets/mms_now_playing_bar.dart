import 'package:flutter/material.dart';

import '../audio/mms_playback_bridge.dart';
import '../theme/mms_theme.dart';

class MmsNowPlayingBar extends StatefulWidget {
  const MmsNowPlayingBar({super.key});

  @override
  State<MmsNowPlayingBar> createState() => _MmsNowPlayingBarState();
}

class _MmsNowPlayingBarState extends State<MmsNowPlayingBar> {
  final MmsPlaybackBridge _playback = MmsPlaybackBridge();
  late final Stream<MmsPlaybackState> _states;

  @override
  void initState() {
    super.initState();
    _states = _playback.playbackState;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MmsPlaybackState>(
      stream: _states,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final hasTrack = state != null && state.title.isNotEmpty;
        final enabled = hasTrack && snapshot.connectionState == ConnectionState.active;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            color: MmsColors.surface.withValues(alpha: 0.88),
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
                  color: MmsColors.violet.withValues(alpha: 0.18),
                ),
                child: const Icon(Icons.music_note_rounded,
                    color: MmsColors.cyan),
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
                        color: MmsColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasTrack
                          ? (state.isPlaying ? 'NOW PLAYING' : 'PAUSED')
                          : 'Your Mms player will appear here',
                      style: const TextStyle(
                        color: MmsColors.muted,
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
                color: MmsColors.text,
                disabledColor: MmsColors.muted.withValues(alpha: 0.35),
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
                color: MmsColors.cyan,
                iconSize: 30,
                disabledColor: MmsColors.muted.withValues(alpha: 0.35),
              ),
              IconButton(
                tooltip: 'Next',
                onPressed: enabled ? _playback.next : null,
                icon: const Icon(Icons.skip_next_rounded),
                color: MmsColors.text,
                disabledColor: MmsColors.muted.withValues(alpha: 0.35),
              ),
              IconButton(
                tooltip: 'Stop and clear queue',
                onPressed: enabled ? _playback.stop : null,
                icon: const Icon(Icons.stop_circle_outlined),
                color: MmsColors.text,
                disabledColor: MmsColors.muted.withValues(alpha: 0.35),
              ),
            ],
          ),
        );
      },
    );
  }
}
