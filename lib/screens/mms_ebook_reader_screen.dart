import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:just_audio/just_audio.dart';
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
  Timer? _sleep;
  DateTime? _sleepDeadline;
  String _language = 'en-US', _sound = 'rain';
  bool _speaking = false, _ready = false, _ambienceOn = true, _generating = false, _femaleVoice = false;
  String _generationStatus = '', _resolvedVoiceName = '';
  int _sleepMinutes = 0;
  double _fontSize = 18, _volume = .13;

  @override
  void initState() {
    super.initState();
    _language = widget.book.language == 'bn' ? 'bn-BD' : (widget.book.language == 'hi' ? 'hi-IN' : 'en-US');
    _prepare();
  }
  Future<void> _prepare() async {
    try {
      await _loadSound();
      _playbackSubscription = _playback.playbackState.listen((state) {
        if (!mounted || state.title != widget.book.title) return;
        if (_speaking != state.isPlaying) setState(() => _speaking = state.isPlaying);
        if (!state.isPlaying && _ambience.playing) _ambience.pause();
      });
      await _restoreSleepTimer();
      final connected = await _notevibes.hasApiKey();
      if (mounted) setState(() => _ready = connected);
    } catch (_) { if (mounted) setState(() => _ready = false); }
  }
  Future<void> _loadSound() async {
    await _ambience.setAudioSource(_AmbientSource(_sound));
    await _ambience.setLoopMode(LoopMode.one);
    await _ambience.setVolume(_volume);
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
      _toast('Notevibes connected. Narration cost is checked before generation.');
    } catch (e) { _toast(e.toString()); }
  }

  Future<void> _speak() async {
    final languageCode = _language.startsWith('bn') ? 'bn' : (_language.startsWith('hi') ? 'hi' : 'en');
    final savedVoice = await _notevibes.savedVoiceId(languageCode, female: _femaleVoice);
    if (savedVoice != null) {
      final cached = await _notevibes.cachedNarration(title: widget.book.title, text: widget.text, voice: savedVoice);
      if (cached != null) {
        if (mounted) setState(() => _generationStatus = 'Playing saved narration · no extra credits');
        await _playNarration(cached);
        return;
      }
    }
    if (!_ready) { await _connectNotevibes(); if (!_ready || !mounted) return; }
    setState(() { _generating = true; _generationStatus = 'Finding a natural $languageCode narrator…'; });
    try {
      final voice = savedVoice ?? await _notevibes.resolveVoice(languageCode, female: _femaleVoice);
      if (!mounted) return;
      setState(() { _resolvedVoiceName = voice; _generationStatus = 'Checking narration cost…'; });
      final quote = await _notevibes.estimate(
        title: widget.book.title, text: widget.text, voice: voice, language: languageCode,
      );
      if (!mounted) return;
      setState(() => _generating = false);
      final approved = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Generate Night Radio narration?'),
        content: Text('Estimated cost: ${quote.estimatedCredits} credits\\nAvailable balance: ${quote.currentBalance} credits\\n\\nVoice: ${_resolvedVoiceName.isEmpty ? voice : _resolvedVoiceName}\\nStyle: warm, expressive, slow bedtime storyteller.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Generate')),
        ],
      )) ?? false;
      if (!approved) {
        if (mounted) setState(() => _generationStatus = '');
        return;
      }
      if (!mounted) return;
      if (!quote.sufficient) {
        setState(() => _generationStatus = 'Not enough Notevibes credits');
        _toast('Notevibes credits are insufficient. Top up your account first.');
        return;
      }
      setState(() { _generating = true; _speaking = false; _generationStatus = 'Preparing narrator…'; });
      final rendered = await _notevibes.generate(
        title: widget.book.title, text: widget.text, voice: voice, language: languageCode,
        onStatus: (status) { if (mounted) setState(() => _generationStatus = status == 'queued' ? 'Waiting in voice queue…' : 'Creating natural narration…'); },
      );
      if (mounted) setState(() { _generating = false; _generationStatus = 'Playing · ${rendered.credits} credits'; });
      await _playNarration(rendered.file);
    } catch (e) {
      if (mounted) setState(() { _generating = false; _speaking = false; _generationStatus = ''; });
      _toast('Notevibes narration failed: $e');
    }
  }
  Future<void> _playNarration(File file) async {
    await _playback.play(file.uri.toString(),
      title: widget.book.title,
      artist: 'Night Radio · $_language',
      album: 'MMS eBook',
    );
    await _playback.setVolume(1);
    if (_ambienceOn) await _ambience.play();
    final deadline = _sleepDeadline;
    if (deadline != null) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining.inMinutes >= 10) {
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
    if (minutes >= 10) {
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
        for (final n in [10, 15, 20, 30, 45, 60, 90, 120])
          ListTile(title: Text('$n minutes', style: const TextStyle(color: Colors.white)), onTap: () => Navigator.pop(ctx, n)),
        ListTile(title: const Text('Cancel timer', style: TextStyle(color: Colors.white70)), onTap: () => Navigator.pop(ctx, 0)),
      ])));
    if (value != null) await _setTimer(value);
  }
  @override
  void dispose() {
    _sleep?.cancel(); _playbackSubscription?.cancel(); _ambience.dispose(); _notevibes.dispose(); super.dispose();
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
                DropdownMenuItem(value: 'bn-BD', child: Text('বাংলা')),
                DropdownMenuItem(value: 'en-US', child: Text('English')),
                DropdownMenuItem(value: 'hi-IN', child: Text('हिन्दी')),
              ],
              onChanged: (v) async {
                if (v == null) return;
                await _pause(); _language = v;
                _resolvedVoiceName = '';
                if (mounted) setState(() {});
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
            ChoiceChip(label: const Text('Male narrator'), selected: !_femaleVoice,
              onSelected: (_) => setState(() { _femaleVoice = false; _resolvedVoiceName = ''; })),
            const SizedBox(width: 6),
            ChoiceChip(label: const Text('Female narrator'), selected: _femaleVoice,
              onSelected: (_) => setState(() { _femaleVoice = true; _resolvedVoiceName = ''; })),
          ]),
          if (_resolvedVoiceName.isNotEmpty)
            Align(alignment: Alignment.centerRight, child: Text(_resolvedVoiceName, style: const TextStyle(color: Colors.white38, fontSize: 8))),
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
                DropdownMenuItem(value: 'rain', child: Text('Rain')),
                DropdownMenuItem(value: 'ocean', child: Text('Ocean')),
                DropdownMenuItem(value: 'wind', child: Text('Wind')),
                DropdownMenuItem(value: 'melody', child: Text('Soft melody')),
              ],
              onChanged: (v) async {
                if (v == null) return; _sound = v; await _loadSound();
                if (_speaking && _ambienceOn) await _ambience.play();
                if (mounted) setState(() {});
              }),
            Switch(value: _ambienceOn, onChanged: (v) async {
              setState(() => _ambienceOn = v);
              if (v && _speaking) await _ambience.play(); else await _ambience.pause();
            }),
          ]),
          Slider(value: _volume, min: 0, max: .35,
            onChanged: (v) { setState(() => _volume = v); _ambience.setVolume(v); }),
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
      final tone = mode == 'ocean' ? math.sin(2 * math.pi * .18 * t) * .13 :
        (mode == 'wind' ? math.sin(2 * math.pi * .09 * t) * .11 :
        (mode == 'melody'
          ? math.sin(2 * math.pi * 220 * t) * .035 +
            math.sin(2 * math.pi * 277.18 * t) * .025 +
            math.sin(2 * math.pi * 329.63 * t) * .018
          : 0.0));
      final noiseLevel = mode == 'rain' ? .10 : (mode == 'melody' ? 0.0 : .065);
      final l = (noise * noiseLevel + low * (mode == 'melody' ? 0.0 : .12) + tone) * swell;
      final r = (noise * noiseLevel * .95 + low * (mode == 'melody' ? 0.0 : .115) + tone * .97) * swell;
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
