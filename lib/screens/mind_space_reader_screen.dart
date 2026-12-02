import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/mms_playback_bridge.dart';
import '../audio/mms_story_narrator.dart';
import 'mind_space_online_reader_screen.dart';

const _ink = Color(0xFFF9F7FF);
const _muted = Color(0xFFD7D7F2);
const _paper = Color(0xFFE8D9B9);

/// Locally synthesized ambience; not a binaural or medical treatment.
class _AmbientToneSource extends StreamAudioSource {
  _AmbientToneSource(String profile) : _bytes = _makeWave(profile);
  final Uint8List _bytes;

  static Uint8List _makeWave(String profile) {
    const rate = 22050;
    const seconds = 12;
    const channels = 2;
    const sampleCount = rate * seconds;
    final base = profile == 'delta' ? 55.0 : (profile == 'alpha' ? 174.0 : 110.0);
    final dataLength = sampleCount * channels * 2;
    final bytes = Uint8List(44 + dataLength);
    final header = ByteData.sublistView(bytes);
    void putText(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes[offset + i] = value.codeUnitAt(i);
      }
    }
    putText(0, 'RIFF');
    header.setUint32(4, 36 + dataLength, Endian.little);
    putText(8, 'WAVE');
    putText(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, rate, Endian.little);
    header.setUint32(28, rate * channels * 2, Endian.little);
    header.setUint16(32, channels * 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    putText(36, 'data');
    header.setUint32(40, dataLength, Endian.little);
    final samples = ByteData.sublistView(bytes, 44);
    for (var i = 0; i < sampleCount; i++) {
      final t = i / rate;
      final fade = math.min(1.0, math.min(i / (rate * 2), (sampleCount - 1 - i) / (rate * 2)));
      final drift = 0.88 + 0.12 * math.sin(2 * math.pi * t / 19);
      final left = (0.10 * math.sin(2 * math.pi * base * t) + 0.035 * math.sin(2 * math.pi * base * 1.5 * t + 0.5)) * drift * fade;
      final right = (0.10 * math.sin(2 * math.pi * base * 1.003 * t + 0.2) + 0.032 * math.sin(2 * math.pi * base * 1.49 * t + 0.8)) * drift * fade;
      samples.setInt16(i * 4, (left * 32767).round().clamp(-32768, 32767).toInt(), Endian.little);
      samples.setInt16(i * 4 + 2, (right * 32767).round().clamp(-32768, 32767).toInt(), Endian.little);
    }
    return bytes;
  }

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final from = start ?? 0;
    final to = end ?? _bytes.length;
    return StreamAudioResponse(
      sourceLength: _bytes.length,
      contentLength: to - from,
      offset: from,
      stream: Stream.value(_bytes.sublist(from, to)),
      contentType: 'audio/wav',
    );
  }
}


class MindSpaceReaderScreen extends StatefulWidget {
  const MindSpaceReaderScreen({
    super.key,
    required this.bookTitle,
    required this.bookStructure,
    this.readingText,
    this.narrationAudioByLanguage,
    this.sourceUrl,
    this.sourceEdition,
  });

  final String bookTitle;
  final String bookStructure;
  /// A verified edition only. Text is never passed to generic device TTS.
  final String? readingText;
  /// Authorized, quality-checked narration recordings keyed by en-US, bn-BD or hi-IN.
  final Map<String, String>? narrationAudioByLanguage;
  final String? sourceUrl;
  final String? sourceEdition;

  @override
  State<MindSpaceReaderScreen> createState() => _MindSpaceReaderScreenState();
}

class _MindSpaceReaderScreenState extends State<MindSpaceReaderScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _waveController;
  final MmsPlaybackBridge _playback = MmsPlaybackBridge();
  final AudioPlayer _ambient = AudioPlayer();
  final MmsStoryNarrator _storyNarrator = MmsStoryNarrator();
  StreamSubscription<MmsPlaybackState>? _playbackSubscription;
  SharedPreferences? _prefs;
  Timer? _timer;

  int _remaining = -1; // -1 means no timer; 0 means the timer has expired.
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _rate = 1.0;
  double _volume = .78;
  double _ambientVolume = .12;
  String _ambientProfile = 'theta';
  String _language = 'en-US';
  bool _ambientEnabled = true;
  bool _playing = false;
  bool _offlineNarrating = false;
  int _storySegment = 0;
  int _storySegmentCount = 0;
  bool _bookmark = false;
  bool _ready = false;
  String? _error;

  String get _key => 'mindspace.' + widget.bookTitle;
  String? get _audioUri => widget.narrationAudioByLanguage?[_language];

  List<String> get _availableLanguages {
    final audioLanguages = (widget.narrationAudioByLanguage ?? const <String, String>{})
        .entries.where((entry) {
          final uri = Uri.tryParse(entry.value);
          return MmsStoryNarrator.supportedLanguages.containsKey(entry.key) &&
              uri != null && uri.scheme == 'https' &&
              uri.hasAuthority && uri.userInfo.isEmpty;
        }).map((entry) => entry.key).toList();
    if (widget.readingText != null && widget.readingText!.trim().isNotEmpty) {
      return MmsStoryNarrator.supportedLanguages.keys.toList();
    }
    return audioLanguages;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waveController = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
    _init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _waveController.repeat();
    } else {
      _waveController.stop();
    }
  }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    _position = Duration(
      milliseconds: _prefs?.getInt(_key + '.positionMs') ?? 0,
    );
    final languages = _availableLanguages;
    if (languages.isNotEmpty && !languages.contains(_language)) {
      _language = languages.first;
    }

    await _ambient.setAudioSource(_AmbientToneSource(_ambientProfile));
    await _ambient.setLoopMode(LoopMode.one);
    await _ambient.setVolume(_ambientVolume);

    _playbackSubscription = _playback.playbackState.listen((state) {
      if (!mounted || state.title != widget.bookTitle) return;
      setState(() {
        _playing = state.isPlaying;
        _position = state.position;
        _duration = state.duration;
      });
      _save();
    });
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _save() async {
    await _prefs?.setInt(_key + '.positionMs', _position.inMilliseconds);
  }

  Future<void> _listen() async {
    final uri = _audioUri;
    if (!_ready || _remaining == 0) return;

    if (uri == null && widget.readingText != null && widget.readingText!.trim().isNotEmpty) {
      try {
        if (_offlineNarrating && _storyNarrator.isPaused) {
          setState(() { _playing = true; _error = null; });
          if (_ambientEnabled) await _ambient.play();
          await _storyNarrator.resume(onProgress: (current, total) {
            if (mounted) setState(() { _storySegment = current; _storySegmentCount = total; });
          });
        } else {
          setState(() { _bookmark = false; _error = null; _playing = true; _offlineNarrating = true; });
          if (_ambientEnabled) await _ambient.play();
          await _storyNarrator.start(
            widget.readingText!,
            language: _language,
            rate: _rate.clamp(.32, .55).toDouble(),
            onProgress: (current, total) {
              if (mounted) setState(() { _storySegment = current; _storySegmentCount = total; });
            },
          );
        }
        if (mounted) setState(() { _playing = false; _offlineNarrating = false; });
      } catch (error) {
        await _ambient.pause();
        if (mounted) setState(() {
          _playing = false;
          _offlineNarrating = false;
          _error = error.toString().replaceFirst('Bad state: ', '');
        });
      }
      return;
    }
    if (uri == null) return;

    final parsed = Uri.tryParse(uri);
    if (parsed == null ||
        parsed.scheme != 'https' ||
        !parsed.hasAuthority ||
        parsed.userInfo.isNotEmpty) {
      if (mounted) {
        setState(() => _error = 'This narration source is not a verified secure audio link.');
      }
      return;
    }

    setState(() {
      _bookmark = false;
      _error = null;
    });

    try {
      await _playback.play(
        uri,
        title: widget.bookTitle,
        artist: 'Late Night Radio · $_language',
        album: 'Mind Space',
      );
      if (_position > Duration.zero) {
        await _playback.seekTo(_position);
      }
      await _playback.setVolume(_volume);
      await _playback.setSpeed(_rate);
      if (_ambientEnabled) await _ambient.play();
    } catch (_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _error = 'Narration could not start. Please try again.';
        });
      }
    }
  }

  Future<void> _pause({bool expired = false}) async {
    if (_offlineNarrating) {
      if (expired) {
        await _storyNarrator.stop();
        _offlineNarrating = false;
      } else {
        await _storyNarrator.pause();
      }
    }
    try {
      if (expired) {
        await _playback.stop();
      } else {
        await _playback.pause();
      }
    } catch (_) {}
    await _ambient.pause();
    await _save();
    if (mounted) {
      setState(() {
        _playing = false;
        _bookmark = true;
        if (expired) _remaining = 0;
      });
    }
  }

  void _startTimer(int minutes) {
    _timer?.cancel();
    setState(() {
      _remaining = minutes <= 0 ? -1 : minutes * 60;
      _bookmark = false;
    });

    if (minutes > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        if (_remaining <= 1) {
          timer.cancel();
          _pause(expired: true);
        } else {
          setState(() => _remaining--);
        }
      });
    }
    _listen();
  }

  Future<void> _setAmbientProfile(String profile) async {
    final wasPlaying = _playing;
    _ambientProfile = profile;
    await _ambient.setAudioSource(_AmbientToneSource(profile));
    await _ambient.setLoopMode(LoopMode.one);
    await _ambient.setVolume(_ambientVolume);
    if (wasPlaying && _ambientEnabled) await _ambient.play();
    if (mounted) setState(() {});
  }

  Future<void> _toggleAmbient(bool enabled) async {
    setState(() => _ambientEnabled = enabled);
    if (enabled && _playing) {
      await _ambient.setVolume(_ambientVolume);
      await _ambient.play();
    } else {
      await _ambient.pause();
    }
  }

  Future<void> _chooseTimer() async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF252947),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text('Listening timer', style: TextStyle(
                color: _ink, fontSize: 18, fontWeight: FontWeight.w800,
              )),
            ),
            for (final value in List<int>.generate(12, (index) => (index + 1) * 5))
              ListTile(
                title: Text('$value minutes', style: const TextStyle(color: _ink)),
                onTap: () => Navigator.pop(context, value),
              ),
            ListTile(
              title: const Text('90 minutes · 1.5 hours', style: TextStyle(color: _ink)),
              onTap: () => Navigator.pop(context, 90),
            ),
            ListTile(
              title: const Text('2 hours', style: TextStyle(color: _ink)),
              onTap: () => Navigator.pop(context, 120),
            ),
            ListTile(
              leading: const Icon(Icons.all_inclusive_rounded, color: _ink),
              title: const Text('No Timer · Play full book', style: TextStyle(color: _ink)),
              onTap: () => Navigator.pop(context, 0),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: _ink),
              title: const Text('Custom duration', style: TextStyle(color: _ink)),
              onTap: () => Navigator.pop(context, -1),
            ),
          ],
        ),
      ),
    );

    if (minutes == null) return;
    if (minutes == -1 && mounted) {
      final controller = TextEditingController();
      final custom = await showDialog<int>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFF252947),
          title: const Text('Custom sleep timer', style: TextStyle(color: _ink)),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: _ink),
            decoration: const InputDecoration(
              labelText: 'Minutes (1–720)',
              labelStyle: TextStyle(color: _muted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(controller.text.trim());
                if (value != null && value >= 1 && value <= 720) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: const Text('Start'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (custom != null) _startTimer(custom);
    } else {
      _startTimer(minutes);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _waveController.dispose();
    _timer?.cancel();
    _playbackSubscription?.cancel();
    _ambient.dispose();
    _storyNarrator.dispose();
    super.dispose();
  }

  String _clock(int seconds) =>
      (seconds ~/ 60).toString() + ':' +
      (seconds % 60).toString().padLeft(2, '0');

  String _durationLabel(Duration duration) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(duration.inMinutes)}:${two(duration.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final available = _audioUri != null || (widget.readingText != null && widget.readingText!.trim().isNotEmpty);
    final progress = _duration.inMilliseconds <= 0
        ? 0.0
        : (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _waveController,
              builder: (context, _) => CustomPaint(
                painter: _NightRadioWavePainter(phase: _waveController.value),
                size: Size.infinite,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
            Row(children: [
              IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ink),
              ),
              const Expanded(child: Text('MIND SPACE · NIGHT RADIO', style: TextStyle(
                color: _muted, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w800,
              ))),
              const Padding(
                padding: EdgeInsets.only(right: 18),
                child: Icon(Icons.nights_stay_rounded, color: Color(0xFFE7D5A6)),
              ),
            ]),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(22),
                children: [
                  Text(widget.bookTitle, textAlign: TextAlign.center, style: const TextStyle(
                    color: _ink, fontSize: 27, fontWeight: FontWeight.w800,
                  )),
                  const SizedBox(height: 7),
                  Text(widget.bookStructure, textAlign: TextAlign.center, style: const TextStyle(
                    color: _muted, fontSize: 12,
                  )),
                  const SizedBox(height: 12),
                  if (widget.sourceUrl != null)
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
                        builder: (_) => MindSpaceOnlineReaderScreen(
                          bookTitle: widget.bookTitle,
                          sourceUrl: widget.sourceUrl!,
                          sourceEdition: widget.sourceEdition ?? 'Verified online source',
                        ),
                      )),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const Text('Read Online Edition'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        side: const BorderSide(color: Color(0xFFBDA8FF)),
                      ),
                    )
                  else
                    const Text(
                      'A verified online edition is not linked for this title yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _muted, fontSize: 10),
                    ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 290,
                          height: 185,
                          decoration: BoxDecoration(
                            color: const Color(0xFF624631),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: const [
                              BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 14)),
                            ],
                          ),
                        ),
                        Row(mainAxisSize: MainAxisSize.min, children: [_page(), _page()]),
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 650),
                          curve: Curves.easeInOutCubic,
                          top: _bookmark ? 80 : 5,
                          right: _bookmark ? 83 : 44,
                          child: Container(
                            width: 34,
                            height: 112,
                            decoration: const BoxDecoration(
                              color: _paper,
                              borderRadius: BorderRadius.vertical(bottom: Radius.circular(5)),
                              boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 8)],
                            ),
                            child: const Align(
                              alignment: Alignment.bottomCenter,
                              child: Icon(Icons.bookmark_rounded, color: Color(0xFF9A6846)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_duration > Duration.zero) ...[
                    LinearProgressIndicator(value: progress, minHeight: 3,
                      backgroundColor: Colors.white12, valueColor: const AlwaysStoppedAnimation(Color(0xFFE7D5A6))),
                    const SizedBox(height: 7),
                    Row(children: [
                      Text(_durationLabel(_position), style: const TextStyle(color: _muted, fontSize: 10)),
                      const Spacer(),
                      Text(_durationLabel(_duration), style: const TextStyle(color: _muted, fontSize: 10)),
                    ]),
                    const SizedBox(height: 12),
                  ],
                  if (!available)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.07),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withOpacity(.12)),
                      ),
                      child: const Column(children: [
                        Icon(Icons.headphones_outlined, color: Color(0xFFE7D5A6), size: 28),
                        SizedBox(height: 9),
                        Text('Gentle narration not available yet', style: TextStyle(
                          color: _ink, fontSize: 14, fontWeight: FontWeight.w800,
                        )),
                        SizedBox(height: 7),
                        Text(
                          'A verified narration recording or readable offline text has not been supplied for this edition.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
                        ),
                      ]),
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      value: _language,
                      dropdownColor: const Color(0xFF252947),
                      decoration: const InputDecoration(
                        labelText: 'Narration language',
                        labelStyle: TextStyle(color: _muted),
                      ),
                      style: const TextStyle(color: _ink),
                      items: _availableLanguages.map((language) => DropdownMenuItem(
                        value: language,
                        child: Text(language == 'bn-BD' ? 'বাংলা' :
                          (language == 'hi-IN' ? 'हिन्दी' : 'English')),
                      )).toList(),
                      onChanged: (value) async {
                        if (value == null) return;
                        final wasPlaying = _playing;
                        if (wasPlaying) await _pause();
                        setState(() => _language = value);
                        if (wasPlaying) _listen();
                      },
                    ),
                    _slider('Narration volume', _volume, (value) async {
                      setState(() => _volume = value);
                      await _playback.setVolume(value);
                    }),
                    _slider('Narration speed', _rate, (value) async {
                      setState(() => _rate = value);
                      if (!_offlineNarrating) await _playback.setSpeed(value);
                    }, min: _audioUri == null ? .32 : .75, max: _audioUri == null ? .55 : 1.15),
                    if (_offlineNarrating && _storySegmentCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Story narration · sentence $_storySegment of $_storySegmentCount', style: const TextStyle(color: _muted, fontSize: 11)),
                      ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(.10)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Expanded(child: Text('NIGHT RADIO · AMBIENCE', style: TextStyle(
                              color: _ink, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1,
                            ))),
                            Switch(value: _ambientEnabled, onChanged: _toggleAmbient),
                          ]),
                          DropdownButtonFormField<String>(
                            value: _ambientProfile,
                            dropdownColor: const Color(0xFF252947),
                            decoration: const InputDecoration(
                              labelText: 'Sound atmosphere',
                              labelStyle: TextStyle(color: _muted),
                            ),
                            style: const TextStyle(color: _ink),
                            items: const [
                              DropdownMenuItem(value: 'delta', child: Text('Deep calm ambience')),
                              DropdownMenuItem(value: 'theta', child: Text('Dreamlike ambience')),
                              DropdownMenuItem(value: 'alpha', child: Text('Open focus ambience')),
                            ],
                            onChanged: (value) {
                              if (value != null) _setAmbientProfile(value);
                            },
                          ),
                          _slider('Ambient volume', _ambientVolume, (value) async {
                            setState(() => _ambientVolume = value);
                            await _ambient.setVolume(value);
                          }, min: 0, max: .35),
                          const Text(
                            'Original soft ambient tones. Not a medical or brainwave treatment.',
                            style: TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _chooseTimer,
                          icon: const Icon(Icons.timer_outlined),
                          label: Text(_remaining > 0
                            ? 'Timer ' + _clock(_remaining)
                            : (_remaining == 0 ? 'Timer ended' : 'No timer')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: !_ready ? null : (_playing ? _pause : _listen),
                          icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          label: Text(_playing ? 'Pause' : 'Listen'),
                        ),
                      ),
                    ]),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB7B7), fontSize: 11)),
                      ),
                  ],
                ],
              ),
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _page() => Container(
    width: 139,
    height: 172,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _paper,
      border: Border.all(color: const Color(0xFFBDA783)),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 3, width: 55, color: const Color(0xFFB49A75)),
        const SizedBox(height: 14),
        for (int index = 0; index < 6; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Container(
              height: 2,
              width: index.isEven ? 105 : 88,
              color: const Color(0xFFBDAF96),
            ),
          ),
      ],
    ),
  );

  Widget _slider(
    String label,
    double value,
    ValueChanged<double> change, {
    double min = 0,
    double max = 1,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(color: _muted, fontSize: 12))),
        Text('${(value * 100).round()}%', style: const TextStyle(color: _ink, fontSize: 11)),
      ]),
      Slider(value: value.clamp(min, max).toDouble(), min: min, max: max, onChanged: change),
    ],
  );
}


class _NightRadioWavePainter extends CustomPainter {
  const _NightRadioWavePainter({required this.phase});
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    const palette = [
      Color(0xFF9E91FF),
      Color(0xFF7BCFE0),
      Color(0xFFD8B6E8),
    ];
    for (var wave = 0; wave < palette.length; wave++) {
      paint.color = palette[wave].withOpacity(.11 + wave * .025);
      final path = Path();
      final center = size.height * (.37 + wave * .13);
      final amplitude = size.height * (.025 + wave * .009);
      for (var x = 0.0; x <= size.width; x += 3) {
        final progress = x / size.width;
        final envelope = .35 + .65 * math.sin(math.pi * progress).abs();
        final y = center +
            math.sin(progress * math.pi * (2.1 + wave * .45) + phase * math.pi * 2 + wave) *
                amplitude * envelope +
            math.sin(progress * math.pi * 5.2 - phase * math.pi * 1.3) * amplitude * .22;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NightRadioWavePainter oldDelegate) =>
      oldDelegate.phase != phase;
}
