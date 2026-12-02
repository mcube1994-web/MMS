import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio/mms_ebook_repository.dart';
import '../audio/notevibes_tts_service.dart';
import '../audio/mms_playback_bridge.dart';

class MmsEbookReaderScreen extends StatefulWidget {
  const MmsEbookReaderScreen({super.key, required this.book, required this.text});
  final MmsEbook book;
  final String text;
  @override
  State<MmsEbookReaderScreen> createState() => _MmsEbookReaderScreenState();
}
class _MmsEbookReaderScreenState extends State<MmsEbookReaderScreen> {
  final _notevibes = NotevibesTtsService();
  final _playback = MmsPlaybackBridge();
  StreamSubscription<MmsPlaybackState>? _playbackSubscription;
  final _ambience = AudioPlayer();
  final _voicePreview = AudioPlayer();
  final List<NotevibesVoice> _voices = [];
  Timer? _sleep;
  DateTime? _sleepDeadline;
  String _language = 'en-US', _sound = 'rain';
  String _preferredVoiceName = 'Aoede', _selectedVoiceId = '';
  bool _speaking = false, _ready = false, _ambienceOn = true, _generating = false, _femaleVoice = true, _voiceLoading = false;
  String _generationStatus = '', _resolvedVoiceName = '';
  int _sleepMinutes = 0;
  double _fontSize = 18, _volume = .10, _narrationVolume = .92, _narrationSpeed = .86;

  @override
  void initState() {
    super.initState();
    _language = widget.book.language == 'bn' ? 'bn-BD' : (widget.book.language == 'hi' ? 'hi-IN' : 'en-US');
    _prepare();
  }
  Future<void> _prepare() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('mms.ebooks.currentBookId', widget.book.id);
      final savedSound = preferences.getString('mms.nightRadio.sound');
      if (const ['rain', 'ocean', 'wind', 'melody', 'delta', 'theta', 'alpha', 'ambient'].contains(savedSound)) {
        _sound = savedSound!;
      }
      _ambienceOn = preferences.getBool('mms.nightRadio.ambienceOn') ?? true;
      _volume = (preferences.getDouble('mms.nightRadio.ambienceVolume') ?? .10).clamp(0.0, .35).toDouble();
      _narrationVolume = (preferences.getDouble('mms.nightRadio.narrationVolume') ?? .92).clamp(0.0, 1.0).toDouble();
      _narrationSpeed = (preferences.getDouble('mms.nightRadio.narrationSpeed') ?? .86).clamp(.75, 1.0).toDouble();
      await _loadSound();
      if (mounted) setState(() {});
      _playbackSubscription = _playback.playbackState.listen((state) {
        if (!mounted || state.title != widget.book.title) return;
        if (_speaking != state.isPlaying) setState(() => _speaking = state.isPlaying);
        if (!state.isPlaying && _ambience.playing) _ambience.pause();
      });
      await _restoreSleepTimer();
      final connected = await _notevibes.hasApiKey();
      if (mounted) setState(() => _ready = connected);
      if (connected) await _loadVoices();
    } catch (_) { if (mounted) setState(() => _ready = false); }
  }
  Future<void> _saveAudioPreferences() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('mms.nightRadio.sound', _sound);
    await preferences.setBool('mms.nightRadio.ambienceOn', _ambienceOn);
    await preferences.setDouble('mms.nightRadio.ambienceVolume', _volume);
    await preferences.setDouble('mms.nightRadio.narrationVolume', _narrationVolume);
    await preferences.setDouble('mms.nightRadio.narrationSpeed', _narrationSpeed);
  }

  Future<void> _loadSound() async {
    await _ambience.setAudioSource(_AmbientSource(_sound));
    await _ambience.setLoopMode(LoopMode.one);
    await _ambience.setVolume(_volume);
    await _saveAudioPreferences();
  }
  NotevibesVoice? get _selectedVoice {
    for (final voice in _voices) {
      if (voice.id == _selectedVoiceId) return voice;
    }
    return null;
  }

  Future<void> _loadVoices() async {
    if (!_ready || _voiceLoading) return;
    setState(() => _voiceLoading = true);
    try {
      final voices = await _notevibes.listVoices(locale: _language);
      if (!mounted) return;
      NotevibesVoice? selected;
      for (final voice in voices) {
        if (voice.name.toLowerCase() == _preferredVoiceName.toLowerCase() ||
            voice.id.toLowerCase().endsWith('-${_preferredVoiceName.toLowerCase()}')) {
          selected = voice;
          break;
        }
      }
      selected ??= voices.isEmpty ? null : voices.first;
      final chosen = selected;
      setState(() {
        _voices
          ..clear()
          ..addAll(voices);
        _selectedVoiceId = chosen?.id ?? '';
        if (chosen != null) {
          _preferredVoiceName = chosen.name;
          _resolvedVoiceName = chosen.name;
          _femaleVoice = chosen.gender == 'female';
        }
      });
      if (voices.isEmpty) _toast('No ready Notevibes voices were returned for $_language.');
    } catch (e) {
      if (mounted) _toast('Could not load narrator voices: $e');
    } finally {
      if (mounted) setState(() => _voiceLoading = false);
    }
  }

  Future<void> _selectVoice(String? id) async {
    if (id == null) return;
    NotevibesVoice? selected;
    for (final voice in _voices) {
      if (voice.id == id) { selected = voice; break; }
    }
    final chosen = selected;
    if (chosen == null) return;
    await _voicePreview.stop();
    setState(() {
      _selectedVoiceId = chosen.id;
      _preferredVoiceName = chosen.name;
      _resolvedVoiceName = chosen.name;
      _femaleVoice = chosen.gender == 'female';
    });
  }

  Future<void> _previewSelectedVoice() async {
    final voice = _selectedVoice;
    final sample = voice?.sampleUrl;
    if (sample == null) {
      _toast('A preview sample is not available for this voice.');
      return;
    }
    try {
      await _voicePreview.stop();
      await _voicePreview.setUrl(sample);
      await _voicePreview.play();
    } catch (e) {
      _toast('Voice preview could not play: $e');
    }
  }

  Future<void> _connectNotevibes() async {
    final controller = TextEditingController();
    final key = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Connect Notevibes'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Paste your Notevibes API key. API generation requires an active Notevibes subscription (API access is listed on Pro) and a key with both Read and Write permissions. The key is stored in Android encrypted storage on this device.'),
        const SizedBox(height: 12),
        TextField(controller: controller, obscureText: true, decoration: const InputDecoration(labelText: 'API key', hintText: 'nvb_…')),
        const SizedBox(height: 8),
        const Text('Create/manage your key at notevibes.com/developer', style: TextStyle(fontSize: 11)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Connect')),
      ],
    ));
    controller.dispose();
    if (key == null || key.trim().isEmpty) return;
    try {
      await _notevibes.saveApiKey(key);
      if (mounted) setState(() => _ready = true);
      await _loadVoices();
      _toast('Notevibes connected. Choose and preview a narrator before generating.');
    } catch (e) { _toast(e.toString()); }
  }

  Future<void> _speak() async {
    await _voicePreview.stop();
    if (_voiceLoading) {
      _toast('Please wait while the narrator list loads.');
      return;
    }
    if (!_ready) {
      await _connectNotevibes();
      if (!_ready || !mounted) return;
    }
    if (_voices.isEmpty) await _loadVoices();
    if (!mounted) return;

    final languageCode = _language.startsWith('bn')
        ? 'bn'
        : (_language.startsWith('hi') ? 'hi' : 'en');
    var voice = _selectedVoiceId;
    if (voice.isEmpty) {
      try {
        final resolved = await _notevibes.resolveVoiceDetails(
          languageCode,
          female: _femaleVoice,
          locale: _language,
          preferredName: _preferredVoiceName,
        );
        voice = resolved.id;
        if (mounted) setState(() {
          _selectedVoiceId = resolved.id;
          _resolvedVoiceName = resolved.name;
        });
      } catch (e) {
        _toast('No compatible narrator is available: $e');
        return;
      }
    }

    File? cached;
    List<File>? cachedParts;
    try {
      cached = await _notevibes.cachedNarration(
        title: widget.book.title,
        text: widget.text,
        voice: voice,
      );
      if (cached == null) {
        cachedParts = await _notevibes.cachedBookNarrations(
          title: widget.book.title,
          text: widget.text,
          voice: voice,
        );
      }
    } catch (e) {
      _toast('Could not check saved narration: $e');
      return;
    }
    if (cached != null) {
      if (mounted) setState(() =>
          _generationStatus = 'Playing saved narration · no extra credits');
      await _playNarration([cached]);
      return;
    }
    if (cachedParts != null) {
      if (mounted) setState(() =>
          _generationStatus = 'Playing saved narration · no extra credits');
      await _playNarration(cachedParts);
      return;
    }

    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send this book for Night Radio narration?'),
        content: Text(
          'MMS may upload uncached text parts of “${widget.book.title}” to Notevibes and generate audio using ${_resolvedVoiceName.isEmpty ? _preferredVoiceName : _resolvedVoiceName}. '
          'This API uses one voice for the whole book. Large books are split into multiple jobs; each job may consume credits. '
          'The documented API has no pre-generation balance/quote check, so estimated usage appears only after each job is created. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Upload & generate'),
          ),
        ],
      ),
    ) ?? false;
    if (!approved || !mounted) return;

    setState(() {
      _generating = true;
      _speaking = false;
      _generationStatus = 'Sending approved text to Notevibes…';
    });
    try {
      final rendered = await _notevibes.generateBook(
        title: widget.book.title,
        text: widget.text,
        voice: voice,
        onPartProgress: (part, total) {
          if (mounted) {
            setState(() => _generationStatus =
                'Preparing narration part $part of $total…');
          }
        },
        onEstimatedCredits: (credits) {
          if (mounted) {
            setState(() => _generationStatus =
                'Provider estimate so far: $credits credits · generating…');
          }
        },
        onStatus: (status) {
          if (mounted) {
            setState(() => _generationStatus = status == 'queued'
                ? 'Waiting in Notevibes voice queue…'
                : 'Creating neural narration…');
          }
        },
      );
      final actualCredits = rendered.fold<int>(
        0, (total, part) => total + part.credits,
      );
      if (mounted) {
        setState(() {
          _generating = false;
          _generationStatus = 'Narration ready · ' + actualCredits.toString() + ' credits used';
        });
      }
      await _playNarration(rendered.map((part) => part.file).toList());
    } catch (e) {
      if (mounted) {
        setState(() {
          _generating = false;
          _speaking = false;
          _generationStatus = '';
        });
      }
      _toast('Notevibes narration failed: $e');
    }
  }
  Future<void> _playNarration(List<File> files) async {
    if (files.isEmpty) {
      throw StateError('No narration audio parts are ready to play.');
    }
    final tracks = files.map((file) => MmsTrack(
      uri: file.uri.toString(),
      title: widget.book.title,
      artist: 'Night Radio · $_language',
      album: 'MMS eBook',
    )).toList();
    await _playback.setQueue(tracks);
    await _playback.setVolume(_narrationVolume);
    await _playback.setSpeed(_narrationSpeed);
    if (_ambienceOn) await _ambience.play();
    final deadline = _sleepDeadline;
    if (deadline != null) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining.inMinutes >= 5) {
        try { await _playback.setSleepTimer(remaining); } catch (_) {}
      }
    }
    if (mounted) setState(() => _speaking = true);
  }

  Future<void> _pause() async {
    await _playback.pause();
    await _ambience.setVolume(0);
    await _ambience.pause();
    await _ambience.setVolume(_volume);
    if (mounted) setState(() => _speaking = false);
  }
  void _toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
  Future<void> _restoreSleepTimer() async {
    try {
      final remaining = await _playback.getSleepTimerRemaining();
      if (remaining == null || remaining.inMilliseconds <= 0) return;
      _sleepDeadline = DateTime.now().add(remaining);
      if (mounted) setState(() => _sleepMinutes = (remaining.inSeconds / 60).ceil());
      _scheduleLocalSleepPause(remaining);
    } catch (_) {}
  }

  void _scheduleLocalSleepPause(Duration duration) {
    _sleep?.cancel();
    if (duration <= Duration.zero) return;
    _sleep = Timer(duration, () async {
      await _pause();
      try { await _playback.cancelSleepTimer(); } catch (_) {}
      _sleepDeadline = null;
      if (mounted) { setState(() => _sleepMinutes = 0); _toast('Night Radio বন্ধ। MMS খোলা থাকবে।'); }
    });
  }

  Future<void> _setTimer(int minutes) async {
    _sleep?.cancel();
    _sleepDeadline = minutes > 0 ? DateTime.now().add(Duration(minutes: minutes)) : null;
    if (mounted) setState(() => _sleepMinutes = minutes);
    if (minutes >= 5) {
      try { await _playback.setSleepTimer(Duration(minutes: minutes)); } catch (_) {}
    } else {
      try { await _playback.cancelSleepTimer(); } catch (_) {}
    }
    if (minutes > 0) _scheduleLocalSleepPause(Duration(minutes: minutes));
  }
  Future<void> _chooseTimer() async {
    final value = await showModalBottomSheet<int>(context: context,
      backgroundColor: const Color(0xFF252947),
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(16), child: Text('Sleep timer · MMS stays open', style: TextStyle(color: Colors.white))),
        for (final n in [5, 10, 15, 20, 30, 45, 60, 90, 120])
          ListTile(title: Text('$n minutes', style: const TextStyle(color: Colors.white)), onTap: () => Navigator.pop(ctx, n)),
        ListTile(title: const Text('Cancel timer', style: TextStyle(color: Colors.white70)), onTap: () => Navigator.pop(ctx, 0)),
      ])));
    if (value != null) await _setTimer(value);
  }
  @override
  void dispose() {
    _sleep?.cancel(); _playbackSubscription?.cancel(); _ambience.dispose(); _voicePreview.dispose(); _notevibes.dispose(); super.dispose();
  }
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_generating,
    child: Scaffold(
    backgroundColor: const Color(0xFF11152B),
    appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white,
      title: Text(widget.book.title, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
    body: Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(22), children: [
        Text(widget.book.author, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 12),
        Text(widget.book.source + ' · ' + widget.book.language.toUpperCase(),
          style: const TextStyle(color: Color(0xFF9EDFCB), fontSize: 10)),
        const SizedBox(height: 20),
        SelectableText(widget.text, style: TextStyle(color: const Color(0xFFF1E8D8),
          fontSize: _fontSize, height: 1.78, fontFamily: 'serif')),
      ])),
      Container(padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        decoration: const BoxDecoration(color: Color(0xFF202542)),
        child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Text('NIGHT RADIO', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.2)),
            const Spacer(),
            DropdownButton<String>(value: _language, dropdownColor: const Color(0xFF252947),
              underline: const SizedBox.shrink(), style: const TextStyle(color: Colors.white, fontSize: 12),
              items: const [
                DropdownMenuItem(value: 'bn-BD', child: Text('বাংলা · Dhaka')),
                DropdownMenuItem(value: 'bn-IN', child: Text('বাংলা · Kolkata')),
                DropdownMenuItem(value: 'en-US', child: Text('English')),
                DropdownMenuItem(value: 'hi-IN', child: Text('हिन्दी')),
              ],
              onChanged: (v) async {
                if (v == null) return;
                await _pause();
                await _voicePreview.stop();
                setState(() {
                  _language = v;
                  _selectedVoiceId = '';
                  _resolvedVoiceName = '';
                  _voices.clear();
                  _preferredVoiceName = 'Aoede';
                  _femaleVoice = true;
                });
                if (_ready) await _loadVoices();
              }),
            IconButton(onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(14, 30).toDouble()),
              icon: const Icon(Icons.text_decrease, color: Colors.white)),
            IconButton(onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(14, 30).toDouble()),
              icon: const Icon(Icons.text_increase, color: Colors.white)),
          ]),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _generating ? null : (_speaking ? _pause : _speak),
              icon: Icon(_generating ? Icons.hourglass_top : (_speaking ? Icons.pause : Icons.play_arrow)),
              label: Text(_generating ? 'Creating voice…' : (_speaking ? 'Pause story' : 'Read aloud'))),
            const SizedBox(width: 8),
            OutlinedButton.icon(onPressed: _chooseTimer, icon: const Icon(Icons.bedtime),
              label: Text(_sleepMinutes > 0 ? '$_sleepMinutes min' : 'Sleep timer')),
          ]),
          Row(children: [
            const Text('Narrator voice', style: TextStyle(color: Colors.white70, fontSize: 11)),
            const Spacer(),
            if (_voiceLoading)
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            IconButton(
              tooltip: 'Preview selected voice',
              onPressed: _selectedVoice?.sampleUrl == null ? null : _previewSelectedVoice,
              icon: const Icon(Icons.play_circle_outline, color: Colors.white),
            ),
          ]),
          DropdownButtonFormField<String>(
            value: _voices.any((voice) => voice.id == _selectedVoiceId) ? _selectedVoiceId : null,
            isExpanded: true,
            dropdownColor: const Color(0xFF252947),
            decoration: const InputDecoration(
              labelText: 'Choose a real Notevibes voice',
              labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
            ),
            style: const TextStyle(color: Colors.white, fontSize: 12),
            hint: Text(_ready ? 'Load voices to choose' : 'Connect Notevibes first',
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
            items: _voices.map((voice) => DropdownMenuItem(
              value: voice.id,
              child: Text('${voice.name} · ${voice.gender}',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: _voiceLoading ? null : _selectVoice,
          ),
          if (_selectedVoice != null && _selectedVoice!.description.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text([
                  if (_selectedVoice!.accent.isNotEmpty) _selectedVoice!.accent,
                  _selectedVoice!.description,
                ].join(' · '),
                  style: const TextStyle(color: Colors.white54, fontSize: 9),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Text(
              'The TTS API renders one selected voice per book. Character-by-character casting and SSML pause controls are not exposed by this API.',
              style: TextStyle(color: Colors.white38, fontSize: 9, height: 1.35),
            ),
          ),
          if (_generationStatus.isNotEmpty)
            Padding(padding: const EdgeInsets.only(bottom: 6),
              child: Text(_generationStatus, style: const TextStyle(color: Color(0xFF9EDFCB), fontSize: 10))),
          Row(children: [
            Expanded(child: Text(_ready ? 'Notevibes neural narration connected' : 'Connect Notevibes for natural AI narration',
              style: const TextStyle(color: Colors.white54, fontSize: 9))),
            TextButton(onPressed: _connectNotevibes, child: Text(_ready ? 'Change key' : 'Connect')),
          ]),
          Row(children: [
            const Icon(Icons.water_drop_outlined, color: Color(0xFF9CCFEA), size: 17),
            const SizedBox(width: 6),
            const Text('Background', style: TextStyle(color: Colors.white70, fontSize: 11)),
            const Spacer(),
            DropdownButton<String>(value: _sound, dropdownColor: const Color(0xFF252947),
              underline: const SizedBox.shrink(), style: const TextStyle(color: Colors.white, fontSize: 11),
              items: const [
                DropdownMenuItem(value: 'rain', child: Text('Soft rain')),
                DropdownMenuItem(value: 'ocean', child: Text('Ocean waves')),
                DropdownMenuItem(value: 'wind', child: Text('Gentle wind')),
                DropdownMenuItem(value: 'melody', child: Text('Soft melody')),
                DropdownMenuItem(value: 'delta', child: Text('Delta-style drone · 2 Hz')),
                DropdownMenuItem(value: 'theta', child: Text('Theta-style · 6 Hz')),
                DropdownMenuItem(value: 'alpha', child: Text('Alpha-style · 10 Hz')),
                DropdownMenuItem(value: 'ambient', child: Text('Deep ambient bed')),
              ],
              onChanged: (v) async {
                if (v == null) return; _sound = v; await _loadSound();
                if (_speaking && _ambienceOn) await _ambience.play();
                if (mounted) setState(() {});
              }),
            Switch(value: _ambienceOn, onChanged: (v) async {
              setState(() => _ambienceOn = v);
              unawaited(_saveAudioPreferences());
              if (v && _speaking) await _ambience.play(); else await _ambience.pause();
            }),
          ]),
          Row(children: [
            const Text('Narration volume', style: TextStyle(color: Colors.white70, fontSize: 10)),
            Expanded(child: Slider(value: _narrationVolume, min: 0, max: 1,
              onChanged: (v) {
                setState(() => _narrationVolume = v);
                unawaited(_saveAudioPreferences());
                if (_speaking) _playback.setVolume(v);
              })),
          ]),
          Row(children: [
            const Text('Narration speed', style: TextStyle(color: Colors.white70, fontSize: 10)),
            Expanded(child: Slider(value: _narrationSpeed, min: .75, max: 1.0, divisions: 5,
              onChanged: (v) {
                setState(() => _narrationSpeed = v);
                unawaited(_saveAudioPreferences());
                if (_speaking) _playback.setSpeed(v);
              })),
            Text('${_narrationSpeed.toStringAsFixed(2)}×', style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ]),
          Slider(value: _volume, min: 0, max: .35,
            onChanged: (v) {
              setState(() => _volume = v);
              unawaited(_saveAudioPreferences());
              _ambience.setVolume(v);
            }),
          const Text(
            'Slow, clear storyteller playback. Background textures are for relaxation only; binaural-style tones are optional and are not proven to improve memory, brain power or physical recovery. Headphones are needed to perceive stereo beat effects.',
            style: TextStyle(color: Colors.white54, fontSize: 9, height: 1.4),
          ),
          const SizedBox(height: 4),
          const Text('Sleep timer pauses narration and ambience only; MMS stays open. Generated Notevibes audio is saved locally for replay.',
            style: TextStyle(color: Colors.white54, fontSize: 9, height: 1.4)),
        ]))),
    ]),
  ));
}

class _AmbientSource extends StreamAudioSource {
  _AmbientSource(this.mode) : bytes = _make(mode);
  final String mode;
  final Uint8List bytes;
  static Uint8List _make(String mode) {
    const rate = 22050, seconds = 8, channels = 2, count = rate * seconds;
    const length = count * channels * 2;
    final b = Uint8List(44 + length), h = ByteData.sublistView(b);
    void tag(int at, String value) { for (var i = 0; i < value.length; i++) { b[at + i] = value.codeUnitAt(i); } }
    tag(0, 'RIFF'); h.setUint32(4, 36 + length, Endian.little); tag(8, 'WAVE');
    tag(12, 'fmt '); h.setUint32(16, 16, Endian.little); h.setUint16(20, 1, Endian.little);
    h.setUint16(22, channels, Endian.little); h.setUint32(24, rate, Endian.little);
    h.setUint32(28, rate * channels * 2, Endian.little); h.setUint16(32, channels * 2, Endian.little);
    h.setUint16(34, 16, Endian.little); tag(36, 'data'); h.setUint32(40, length, Endian.little);
    final data = ByteData.sublistView(b, 44); var seed = 1234567, low = 0.0;
    for (var i = 0; i < count; i++) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final noise = seed / 0x3fffffff - 1.0; low = low * .94 + noise * .06;
      final t = i / rate, swell = .82 + .18 * math.sin(2 * math.pi * t / 7.5);
      final beatHz = mode == 'delta' ? 2.0 : (mode == 'theta' ? 6.0 : 10.0);
      final binaural = mode == 'delta' || mode == 'theta' || mode == 'alpha';
      final leftTone = binaural
          ? math.sin(2 * math.pi * 180 * t) * .018
          : (mode == 'ocean'
              ? math.sin(2 * math.pi * .18 * t) * .13
              : (mode == 'wind'
                  ? math.sin(2 * math.pi * .09 * t) * .11
                  : (mode == 'melody'
                      ? math.sin(2 * math.pi * 220 * t) * .035 +
                          math.sin(2 * math.pi * 277.18 * t) * .025 +
                          math.sin(2 * math.pi * 329.63 * t) * .018
                      : (mode == 'ambient'
                          ? math.sin(2 * math.pi * 110 * t) * .025
                          : 0.0))));
      final rightTone = binaural
          ? math.sin(2 * math.pi * (180 + beatHz) * t) * .018
          : leftTone * .97;
      final noiseLevel = mode == 'rain' ? .075 :
          (mode == 'melody' || binaural ? 0.0 :
          (mode == 'ambient' ? .025 : .045));
      final bed = low * (mode == 'melody' || binaural ? 0.0 : .10);
      final l = (noise * noiseLevel + bed + leftTone) * swell;
      final r = (noise * noiseLevel * .95 + bed * .97 + rightTone) * swell;
      data.setInt16(i * 4, (l * 32767).round().clamp(-32768, 32767).toInt(), Endian.little);
      data.setInt16(i * 4 + 2, (r * 32767).round().clamp(-32768, 32767).toInt(), Endian.little);
    }
    return b;
  }
  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final from = start ?? 0, to = end ?? bytes.length;
    return StreamAudioResponse(sourceLength: bytes.length, contentLength: to - from,
      offset: from, stream: Stream.value(bytes.sublist(from, to)), contentType: 'audio/wav');
  }
}
