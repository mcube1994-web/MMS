import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio/mms_ebook_repository.dart';
import '../audio/fish_audio_tts_service.dart';
import '../audio/mms_playback_bridge.dart';

class MmsEbookReaderScreen extends StatefulWidget {
  const MmsEbookReaderScreen({super.key, required this.book, required this.text, this.autoStartNarration = false});
  final MmsEbook book;
  final String text;
  final bool autoStartNarration;
  @override
  State<MmsEbookReaderScreen> createState() => _MmsEbookReaderScreenState();
}
class _MmsEbookReaderScreenState extends State<MmsEbookReaderScreen> {
  final _fishAudio = FishAudioTtsService();
  final _playback = MmsPlaybackBridge();
  StreamSubscription<MmsPlaybackState>? _playbackSubscription;
  MmsPlaybackState? _latestPlaybackState;
  String _narrationKey = '';
  DateTime _lastProgressWriteAt = DateTime.fromMillisecondsSinceEpoch(0);
  final _ambience = AudioPlayer();
  final _voicePreview = AudioPlayer();
  final _readerScrollController = ScrollController();
  Timer? _sleep;
  Timer? _readingProgressTimer;
  DateTime? _sleepDeadline;
  String _language = 'en-US', _sound = 'wave_normal', _mood = 'normal';
  String _selectedVoiceId = '';
  bool _speaking = false, _ready = false, _ambienceOn = true, _generating = false;
  bool _cancelNarrationRequested = false;
  String _generationStatus = '';
  int _sleepMinutes = 0;
  double _fontSize = 18, _volume = .10, _narrationVolume = .92, _narrationSpeed = .86;

  List<String> get _availableNarrationLocales => switch (widget.book.language) {
    'bn' => const ['bn-BD', 'bn-IN'],
    'hi' => const ['hi-IN'],
    _ => const ['en-US'],
  };

  @override
  void initState() {
    super.initState();
    _language = widget.book.language == 'bn' ? 'bn-BD' : (widget.book.language == 'hi' ? 'hi-IN' : 'en-US');
    _readerScrollController.addListener(_scheduleReadingProgressSave);
    _prepare();
  }
  Future<void> _prepare() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('mms.ebooks.currentBookId', widget.book.id);
      final savedReadingOffset = preferences.getDouble('mms.ebooks.readingOffset.${widget.book.id}') ?? 0.0;
      final savedSound = preferences.getString('mms.nightRadio.sound');
      final savedMood = preferences.getString('mms.nightRadio.mood');
      if (const ['mind_fresh', 'recharge', 'normal'].contains(savedMood)) {
        _mood = savedMood!;
        _sound = _soundForMood(_mood);
      } else if (const ['rain', 'ocean', 'wind', 'melody', 'delta', 'theta', 'alpha', 'ambient', 'wave_mind_fresh', 'wave_recharge', 'wave_normal'].contains(savedSound)) {
        _sound = savedSound!;
        _mood = const {'wave_mind_fresh': 'mind_fresh', 'wave_recharge': 'recharge', 'wave_normal': 'normal'}[savedSound] ?? 'custom';
      }
      _ambienceOn = preferences.getBool('mms.nightRadio.ambienceOn') ?? true;
      _volume = (preferences.getDouble('mms.nightRadio.ambienceVolume') ?? .10).clamp(0.0, .35).toDouble();
      _narrationVolume = (preferences.getDouble('mms.nightRadio.narrationVolume') ?? .92).clamp(0.0, 1.0).toDouble();
      _narrationSpeed = (preferences.getDouble('mms.nightRadio.narrationSpeed') ?? .86).clamp(.75, 1.0).toDouble();
      await _loadSound();
      if (mounted) setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_readerScrollController.hasClients) return;
        final maxOffset = _readerScrollController.position.maxScrollExtent;
        _readerScrollController.jumpTo(savedReadingOffset.clamp(0.0, maxOffset).toDouble());
      });
      _playbackSubscription = _playback.playbackState.listen((state) {
        if (!mounted || state.title != widget.book.title) return;
        _latestPlaybackState = state;
        if (_narrationKey.isNotEmpty && state.queueSize > 0) {
          _persistNarrationProgress(state);
        }
        if (_speaking != state.isPlaying) setState(() => _speaking = state.isPlaying);
        // Keep the ambience synchronized with MediaSession controls too:
        // notification/lock-screen resume must restore both voice and bed.
        if (state.isPlaying && _ambienceOn) {
          if (!_ambience.playing) {
            unawaited(_ambience.setVolume(_volume).then((_) => _ambience.play()));
          }
        } else if (_ambience.playing) {
          unawaited(_ambience.pause());
        }
      });
      await _restoreSleepTimer();
      final savedVoice = await _fishAudio.savedReferenceId();
      final connected = await _fishAudio.hasApiKey();
      if (mounted) setState(() {
        _ready = connected;
        _selectedVoiceId = savedVoice ?? '';
      });
      if (widget.autoStartNarration) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_speak());
        });
      }
    } catch (_) { if (mounted) setState(() => _ready = false); }
  }
  void _scheduleReadingProgressSave() {
    _readingProgressTimer?.cancel();
    _readingProgressTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(_saveReadingProgress());
    });
  }

  Future<void> _saveReadingProgress() async {
    if (!_readerScrollController.hasClients) return;
    final offset = _readerScrollController.offset;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setDouble(
        'mms.ebooks.readingOffset.${widget.book.id}',
        offset.isFinite && offset > 0 ? offset : 0,
      );
      await preferences.setInt(
        'mms.ebooks.readingUpdatedAt.${widget.book.id}',
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Reading remains available if local progress storage is unavailable.
    }
  }

  String _soundForMood(String mood) => switch (mood) {
    'mind_fresh' => 'wave_mind_fresh',
    'recharge' => 'wave_recharge',
    _ => 'wave_normal',
  };

  Future<void> _setMood(String mood) async {
    if (!const ['mind_fresh', 'recharge', 'normal'].contains(mood)) return;
    setState(() { _mood = mood; _sound = _soundForMood(mood); });
    await _loadSound();
    if (_speaking && _ambienceOn) await _ambience.play();
  }

  Future<void> _saveAudioPreferences() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('mms.nightRadio.mood', _mood);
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
  Future<void> _connectFishAudio() async {
    final keyController = TextEditingController();
    final voiceController = TextEditingController(text: _selectedVoiceId);
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Connect free Fish Audio'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create a free developer API key at fish.audio/app/api-keys. '
              'MMS pins requests to s2.1-pro-free and never switches to a paid model. '
              'The key is stored in Android encrypted storage.',
            ),
            const SizedBox(height: 12),
            TextField(controller: keyController, obscureText: true,
              decoration: const InputDecoration(labelText: 'Fish Audio API key')),
            const SizedBox(height: 12),
            TextField(controller: voiceController,
              decoration: const InputDecoration(labelText: 'Voice model ID (optional)')),
            const SizedBox(height: 6),
            const Text(
              'Leave the voice ID empty for Fish Audio’s default voice. '
              'Find public voice IDs at fish.audio/app/discovery.',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, {
            'key': keyController.text, 'voice': voiceController.text,
          }), child: const Text('Save')),
        ],
      ),
    );
    keyController.dispose();
    voiceController.dispose();
    if (values == null) return;
    try {
      final key = values['key']?.trim() ?? '';
      if (key.isNotEmpty) await _fishAudio.saveApiKey(key);
      await _fishAudio.saveReferenceId(values['voice'] ?? '');
      final connected = await _fishAudio.hasApiKey();
      final savedVoice = await _fishAudio.savedReferenceId();
      if (!connected) {
        _toast('Paste your Fish Audio API key to connect.');
        return;
      }
      if (mounted) setState(() {
        _ready = true;
        _selectedVoiceId = savedVoice ?? '';
      });
      _toast('Fish Audio connected · free model locked · no paid fallback.');
    } catch (e) {
      _toast('Fish Audio setup failed: $e');
    }
  }

  Future<void> _previewFishVoice() async {
    if (!_ready) {
      await _connectFishAudio();
      if (!_ready || !mounted) return;
    }
    final sample = _language.startsWith('bn')
        ? 'শুভরাত্রি। সারাদিনের ব্যস্ততা এবার একটু পাশে রাখুন। ধীরে শ্বাস নিন, আর শান্ত হয়ে গল্পটি শুনুন।'
        : (_language.startsWith('hi')
            ? 'शुभ रात्रि। दिनभर की थकान को थोड़ी देर के लिए पीछे छोड़ दीजिए। आराम से सुनिए।'
            : 'Good evening. Let the noise of the day settle. Take a slow breath, relax, and enjoy the story.');
    try {
      if (mounted) setState(() => _generationStatus = 'Creating a short free voice preview…');
      final files = await _fishAudio.generateBook(
        title: 'Night Radio voice preview',
        text: sample,
        referenceId: _selectedVoiceId.trim(),
        locale: _language,
        onStatus: (status) {
          if (mounted) setState(() => _generationStatus = status);
        },
        isCancelled: () => _cancelNarrationRequested,
      );
      if (!mounted || files.isEmpty) return;
      await _voicePreview.stop();
      await _voicePreview.setFilePath(files.first.path);
      await _voicePreview.play();
      if (mounted) setState(() => _generationStatus = 'Preview ready · Fish Audio S2.1 Pro Free');
    } catch (e) {
      if (mounted) setState(() => _generationStatus = '');
      _toast('Fish Audio voice preview failed: $e');
    }
  }

  Future<void> _editFishVoice() async {
    final controller = TextEditingController(text: _selectedVoiceId);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Night Radio narrator voice'),
        content: TextField(controller: controller,
          decoration: const InputDecoration(
            labelText: 'Fish Audio voice/model ID',
            hintText: 'Paste a voice ID or leave empty for default',
          )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save voice')),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    try {
      await _fishAudio.saveReferenceId(value);
      if (mounted) setState(() => _selectedVoiceId = value.trim());
      _toast('Narrator voice saved. New audio will use this voice.');
    } catch (e) {
      _toast(e.toString());
    }
  }

  Future<void> _speak() async {
    if (!_ready) {
      await _connectFishAudio();
      if (!_ready || !mounted) return;
    }
    final voice = _selectedVoiceId.trim();
    List<File>? cachedParts;
    try {
      cachedParts = await _fishAudio.cachedBookNarrations(
        title: widget.book.title,
        text: widget.text,
        referenceId: voice,
        locale: _language,
      );
    } catch (e) {
      _toast('Could not check saved Fish Audio narration: $e');
      return;
    }
    if (cachedParts != null) {
      if (mounted) setState(() =>
          _generationStatus = 'Playing saved narration · no new API request');
      await _playNarration(cachedParts);
      return;
    }

    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send book text to Fish Audio?'),
        content: Text(
          'MMS will send uncached text from “${widget.book.title}” to Fish Audio using the s2.1-pro-free model. '
          'The provider currently lists this model as free, but access and quotas can change and are not guaranteed. '
          'Fish Audio may retain free-tier requests to improve its models. Do not continue with private or sensitive text. '
          'MMS will not silently switch to a paid model. Your API key stays encrypted on this device. Do you consent?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('I consent & generate')),
        ],
      ),
    ) ?? false;
    if (!approved || !mounted) return;

    setState(() {
      _cancelNarrationRequested = false;
      _generating = true;
      _speaking = false;
      _generationStatus = 'Preparing Fish Audio narration…';
    });
    try {
      final rendered = await _fishAudio.generateBook(
        title: widget.book.title,
        text: widget.text,
        referenceId: voice,
        locale: _language,
        onPartProgress: (part, total) {
          if (mounted) setState(() =>
              _generationStatus = 'Generating narration part $part of $total…');
        },
        onStatus: (status) {
          if (mounted) setState(() => _generationStatus = status);
        },
        isCancelled: () => _cancelNarrationRequested,
      );
      if (mounted) setState(() {
        _generating = false;
        _generationStatus = 'Fish Audio narration ready · saved on this device';
      });
      await _playNarration(rendered);
    } on NarrationCancelledException {
      if (mounted) setState(() {
        _generating = false;
        _speaking = false;
        _generationStatus = 'Narration generation cancelled. Completed parts remain cached.';
      });
    } catch (e) {
      if (mounted) setState(() {
        _generating = false;
        _speaking = false;
        _generationStatus = '';
      });
      _toast('Fish Audio narration could not be generated: $e');
    }
  }

  void _cancelNarrationGeneration() {
    if (!_generating) return;
    setState(() {
      _cancelNarrationRequested = true;
      // Keep the reader locked until the in-flight provider request returns
      // and generateBook observes the cancellation flag between parts.
      _generationStatus = 'Cancelling after the current audio request…';
    });
  }

  Future<void> _playNarration(List<File> files) async {
    if (files.isEmpty) {
      throw StateError('No narration audio parts are ready to play.');
    }
    final narrationKey = [
      widget.book.id,
      _language,
      _selectedVoiceId.trim(),
      ...files.map((file) => file.uri.toString()),
    ].join('|');
    final tracks = files.map((file) => MmsTrack(
      uri: file.uri.toString(),
      title: widget.book.title,
      artist: 'Night Radio · $_language',
      album: 'MMS eBook',
      resumeKey: narrationKey,
    )).toList();
    final preferences = await SharedPreferences.getInstance();
    final progressPrefix = 'mms.ebooks.progress.${widget.book.id}';
    final savedKey = preferences.getString('$progressPrefix.key');
    final savedIndex = savedKey == narrationKey
        ? (preferences.getInt('$progressPrefix.index') ?? 0).clamp(0, tracks.length - 1).toInt()
        : 0;
    final savedPositionMs = savedKey == narrationKey
        ? (preferences.getInt('$progressPrefix.positionMs') ?? 0).clamp(0, 24 * 60 * 60 * 1000).toInt()
        : 0;
    _narrationKey = narrationKey;
    var serviceRestoredQueue = _latestPlaybackState?.resumeKey == narrationKey;
    if (!serviceRestoredQueue) {
      try {
        final restored = await _playback.playbackState
            .firstWhere((state) => state.resumeKey == narrationKey)
            .timeout(const Duration(milliseconds: 600));
        _latestPlaybackState = restored;
        serviceRestoredQueue = true;
      } catch (_) {
        serviceRestoredQueue = false;
      }
    }
    if (!serviceRestoredQueue) {
      await _playback.setQueue(
        tracks,
        startIndex: savedIndex,
        startPosition: Duration(milliseconds: savedPositionMs),
      );
    }
    await _playback.setVolume(_narrationVolume);
    await _playback.setSpeed(_narrationSpeed);
    if (_ambienceOn) await _ambience.play();
    final deadline = _sleepDeadline;
    if (deadline != null) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining.inMinutes >= 15) {
        try { await _playback.setSleepTimer(remaining); } catch (_) {}
      }
    }
    if (mounted) setState(() => _speaking = true);
  }

  Future<void> _pause() async {
    final latest = _latestPlaybackState;
    if (latest != null && latest.title == widget.book.title) {
      await _persistNarrationProgress(latest, force: true);
    }
    await _playback.pause();
    await _ambience.setVolume(0);
    await _ambience.pause();
    await _ambience.setVolume(_volume);
    if (mounted) setState(() => _speaking = false);
  }
  void _toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
  Future<void> _persistNarrationProgress(
    MmsPlaybackState state, {
    bool force = false,
  }) async {
    if (_narrationKey.isEmpty || state.queueSize <= 0 ||
        state.title != widget.book.title) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastProgressWriteAt) < const Duration(seconds: 5)) {
      return;
    }
    _lastProgressWriteAt = now;
    final prefix = 'mms.ebooks.progress.${widget.book.id}';
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('$prefix.key', _narrationKey);
      await preferences.setInt('$prefix.index', state.currentIndex.clamp(0, state.queueSize - 1).toInt());
      await preferences.setInt('$prefix.positionMs', state.position.inMilliseconds.clamp(0, 24 * 60 * 60 * 1000).toInt());
      await preferences.setInt('$prefix.updatedAt', now.millisecondsSinceEpoch);
    } catch (_) {
      // Playback continues even if progress storage is temporarily unavailable.
    }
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
    if (minutes >= 15) {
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
        for (final n in [15, 20, 30, 45, 60, 90, 120])
          ListTile(title: Text('$n minutes', style: const TextStyle(color: Colors.white)), onTap: () => Navigator.pop(ctx, n)),
        ListTile(title: const Text('Cancel timer', style: TextStyle(color: Colors.white70)), onTap: () => Navigator.pop(ctx, 0)),
      ])));
    if (value != null) await _setTimer(value);
  }
  @override
  void dispose() {
    final latest = _latestPlaybackState;
    if (latest != null && latest.title == widget.book.title) {
      unawaited(_persistNarrationProgress(latest, force: true));
    }
    _sleep?.cancel(); _readingProgressTimer?.cancel();
    unawaited(_saveReadingProgress());
    _readerScrollController.removeListener(_scheduleReadingProgressSave);
    _readerScrollController.dispose();
    _playbackSubscription?.cancel(); _ambience.dispose(); _voicePreview.dispose(); _fishAudio.dispose(); super.dispose();
  }
  Widget _moodChip(String value, String label) {
    final selected = _mood == value;
    return ChoiceChip(
      label: Text(label), selected: selected,
      onSelected: (_) => _setMood(value),
      selectedColor: const Color(0xFF7966C8),
      backgroundColor: Colors.white.withOpacity(.07),
      labelStyle: TextStyle(color: selected ? Colors.white : Colors.white70, fontSize: 10),
      side: BorderSide(color: selected ? const Color(0xFFB9A8FF) : Colors.white12),
    );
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
      Expanded(child: ListView(controller: _readerScrollController, padding: const EdgeInsets.all(22), children: [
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
              items: [
                if (_availableNarrationLocales.contains('bn-BD'))
                  const DropdownMenuItem(value: 'bn-BD', child: Text('বাংলা · Dhaka')),
                if (_availableNarrationLocales.contains('bn-IN'))
                  const DropdownMenuItem(value: 'bn-IN', child: Text('বাংলা · Kolkata')),
                if (_availableNarrationLocales.contains('en-US'))
                  const DropdownMenuItem(value: 'en-US', child: Text('English')),
                if (_availableNarrationLocales.contains('hi-IN'))
                  const DropdownMenuItem(value: 'hi-IN', child: Text('हिन्दी')),
              ],
              onChanged: (v) async {
                if (v == null) return;
                await _pause();
                if (mounted) setState(() => _language = v);
              }),
            IconButton(onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(14, 30).toDouble()),
              icon: const Icon(Icons.text_decrease, color: Colors.white)),
            IconButton(onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(14, 30).toDouble()),
              icon: const Icon(Icons.text_increase, color: Colors.white)),
          ]),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _generating ? null : (_speaking ? _pause : _speak),
              icon: Icon(_generating ? Icons.hourglass_top : (_speaking ? Icons.pause : Icons.play_arrow)),
              label: Text(_generating ? 'Creating voice…' : (_speaking ? 'Pause story' : 'Read aloud')))),
            if (_generating) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Cancel narration generation',
                onPressed: _cancelNarrationGeneration,
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
            const SizedBox(width: 8),
            OutlinedButton.icon(onPressed: _chooseTimer, icon: const Icon(Icons.bedtime),
              label: Text(_sleepMinutes > 0 ? '$_sleepMinutes min' : 'Sleep timer')),
          ]),
          Row(children: [
            const Text('Narrator voice', style: TextStyle(color: Colors.white70, fontSize: 11)),
            const Spacer(),
            Flexible(child: Text(
              _selectedVoiceId.isEmpty ? 'Fish Audio default voice' : _selectedVoiceId,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white54, fontSize: 9),
            )),
            IconButton(
              tooltip: 'Generate a short voice preview',
              onPressed: _generating ? null : _previewFishVoice,
              icon: const Icon(Icons.play_circle_outline, color: Colors.white),
            ),
            TextButton(onPressed: _editFishVoice, child: const Text('Change')),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 3, bottom: 5),
            child: Text(
              'Fish Audio S2.1 Pro supports multi-speaker voice IDs. This reader currently uses one narrator voice for the whole book; automatic character-to-speaker casting is not yet wired.',
              style: TextStyle(color: Colors.white38, fontSize: 9, height: 1.35),
            ),
          ),
          if (_generationStatus.isNotEmpty)
            Padding(padding: const EdgeInsets.only(bottom: 6),
              child: Text(_generationStatus, style: const TextStyle(color: Color(0xFF9EDFCB), fontSize: 10))),
          Row(children: [
            Expanded(child: Text(_ready ? 'Fish Audio · S2.1 Pro Free connected' : 'Connect free Fish Audio neural narration',
              style: const TextStyle(color: Colors.white54, fontSize: 9))),
            TextButton(onPressed: _connectFishAudio, child: Text(_ready ? 'Settings' : 'Connect')),
          ]),
          const Align(alignment: Alignment.centerLeft,
            child: Text('NIGHT RADIO WAVE', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.1))),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _moodChip('mind_fresh', 'Mind Fresh'),
            _moodChip('recharge', 'Tired / Recharge'),
            _moodChip('normal', 'Normal'),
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
                DropdownMenuItem(value: 'wave_mind_fresh', child: Text('Mind Fresh wave')),
                DropdownMenuItem(value: 'wave_recharge', child: Text('Recharge wave')),
                DropdownMenuItem(value: 'wave_normal', child: Text('Normal Night Radio wave')),
              ],
              onChanged: (v) async {
                if (v == null) return;
                _sound = v;
                _mood = const {'wave_mind_fresh': 'mind_fresh', 'wave_recharge': 'recharge', 'wave_normal': 'normal'}[v] ?? 'custom';
                await _loadSound();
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
          const Text('Sleep timer pauses narration and ambience only; MMS stays open. Generated Fish Audio audio is saved locally for replay.',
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
      final t = i / rate, swell = .84 + .16 * math.sin(2 * math.pi * t / 8.0);
      final waveProfile = mode == 'wave_mind_fresh' || mode == 'wave_recharge' || mode == 'wave_normal';
      final beatHz = mode == 'delta' ? 2.0 : (mode == 'theta' ? 6.0 : 10.0);
      final binaural = mode == 'delta' || mode == 'theta' || mode == 'alpha';
      final leftTone = waveProfile
          ? (mode == 'wave_mind_fresh'
              ? math.sin(2 * math.pi * 110 * t) * .018 + math.sin(2 * math.pi * 165 * t) * .010 + math.sin(2 * math.pi * 220 * t) * .005
              : (mode == 'wave_recharge'
                  ? math.sin(2 * math.pi * 131 * t) * .016 + math.sin(2 * math.pi * 196 * t) * .011 + math.sin(2 * math.pi * 262 * t) * .007
                  : math.sin(2 * math.pi * 82 * t) * .018 + math.sin(2 * math.pi * 123 * t) * .010 + math.sin(2 * math.pi * 164 * t) * .005))
          : (binaural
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
                          : 0.0)))));
      final rightTone = binaural
          ? math.sin(2 * math.pi * (180 + beatHz) * t) * .018
          : leftTone * .97;
      final noiseLevel = waveProfile ? 0.0 : (mode == 'rain' ? .075 :
          (mode == 'melody' || binaural ? 0.0 :
          (mode == 'ambient' ? .025 : .045)));
      final bed = low * (mode == 'melody' || binaural || waveProfile ? 0.0 : .10);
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
