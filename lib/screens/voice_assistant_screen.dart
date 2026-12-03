import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../audio/mms_playback_bridge.dart';
import 'anime_browser_screen.dart';
import 'equalizer_screen.dart';
import 'online_music_screen.dart';
import 'sound_environment_screen.dart';
import 'visualizer_prototype_screen.dart';
import 'mms_ebook_library_screen.dart';
import 'mms_video_library_screen.dart';

class MmsVoiceAssistantScreen extends StatefulWidget {
  const MmsVoiceAssistantScreen({super.key});
  @override
  State<MmsVoiceAssistantScreen> createState() => _MmsVoiceAssistantScreenState();
}

class _MmsVoiceAssistantScreenState extends State<MmsVoiceAssistantScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final MmsPlaybackBridge _player = MmsPlaybackBridge();
  bool _available = false;
  bool _listening = false;
  bool _wakeMode = false;
  bool _processingResult = false;
  String _heard = '';
  String _message = 'Tap the microphone, say “Hey Juno”, then give a command. Direct push-to-talk also works.';
  List<stt.LocaleName> _locales = const [];
  String? _localeId;

  Future<void> _initialize() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted) setState(() => _listening = status == 'listening');
        },
        onError: (error) {
          if (!_processingResult) _wakeMode = false;
          if (mounted) setState(() {
            _listening = false;
            _message = 'Voice recognition: ${error.errorMsg}. Tap the microphone to retry.';
          });
        },
      );
      final locales = available ? await _speech.locales() : <stt.LocaleName>[];
      final preferred = locales.where((locale) =>
        locale.localeId.toLowerCase().startsWith('bn')).toList();
      final english = locales.where((locale) =>
        locale.localeId.toLowerCase().startsWith('en')).toList();
      if (mounted) setState(() {
        _available = available;
        _locales = locales;
        _localeId = preferred.isNotEmpty ? preferred.first.localeId :
          (english.isNotEmpty ? english.first.localeId :
            (locales.isNotEmpty ? locales.first.localeId : null));
        _message = available
          ? 'Hey Juno is ready. Voice uses the speech service configured on this device.'
          : 'Speech recognition is unavailable on this device.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not start speech recognition: $error');
    }
  }

  Future<void> _toggleListening() async {
    // The microphone is activated only after an explicit user tap.
    if (!_available) {
      await _initialize();
      if (!_available || !mounted) return;
    }
    if (_listening || _wakeMode) {
      _wakeMode = false;
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    _wakeMode = true;
    await _listenWakeCycle();
  }

  Future<void> _listenWakeCycle() async {
    if (!mounted || !_wakeMode || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() {
      _heard = '';
      _message = 'Listening for “Hey Juno”…';
      _listening = true;
    });
    try {
      await _speech.listen(
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 3),
        localeId: _localeId,
        onResult: (result) {
          if (!mounted) return;
          setState(() => _heard = result.recognizedWords);
          if (result.finalResult) {
            _processFinalResult(result.recognizedWords);
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() {
        _listening = false;
        _message = 'Voice recognition stopped. Tap the microphone to try again.';
      });
      _wakeMode = false;
    }
  }

  void _processFinalResult(String raw) {
    // Some recognizers can deliver the same final result more than once.
    // Serialize stop -> command -> next listening cycle to avoid duplicate
    // navigation or playback commands.
    if (_processingResult) return;
    _processingResult = true;
    setState(() => _listening = false);
    unawaited(() async {
      try {
        await _speech.stop();
        await _handleFinalSpeech(raw);
      } catch (error) {
        if (mounted) setState(() => _message = 'Voice command failed: $error');
      } finally {
        _processingResult = false;
        await Future<void>.delayed(const Duration(milliseconds: 550));
        if (mounted && _wakeMode && ModalRoute.of(context)?.isCurrent == true) {
          await _listenWakeCycle();
        }
      }
    }());
  }

  Future<void> _handleFinalSpeech(String raw) async {
    final normalized = raw.toLowerCase();
    final wakeAt = normalized.indexOf('hey juno');
    final bengaliWakeAt = normalized.indexOf('হে জুনো');
    final wakeIndex = wakeAt >= 0 ? wakeAt : bengaliWakeAt;
    if (wakeIndex >= 0) {
      final wakeLength = wakeAt >= 0 ? 7 : 'হে জুনো'.length;
      final command = raw.substring(wakeIndex + wakeLength).replaceFirst(RegExp(r'^[,.:;\s]+'), '').trim();
      if (mounted) setState(() => _message = 'Yes bro.');
      try {
        await _tts.awaitSpeakCompletion(true);
        await _tts.speak('Yes bro.');
      } catch (_) {}
      if (command.isNotEmpty) {
        await _runCommand(command);
      } else {
        if (mounted) setState(() => _message = 'Yes bro. I’m listening for your command.');
      }
      return;
    }
    // Manual push-to-talk remains the fallback when the user does not use a wake phrase.
    await _runCommand(raw);
  }

  Future<void> _runCommand(String raw) async {
    final command = raw.trim().toLowerCase();
    if (command.isEmpty) return;
    setState(() => _message = 'Command: $raw');
    if (command == 'play my book' ||
        command == 'play book' ||
        command == 'start night radio' ||
        command == 'resume my book' ||
        command.contains('আমার বই চালাও') ||
        command.contains('নাইট রেডিও চালাও')) {
      _open(const MmsEbookLibraryScreen(resumeCurrentBook: true));
      _feedback('Opening your saved book in Night Radio.');
      return;
    }
    if (command == 'stop' || command.contains('stop music') ||
        command.contains('বন্ধ করো') || command.contains('সম্পূর্ণ বন্ধ')) {
      await _player.stop();
      _feedback('Playback stopped and the current queue was cleared.');
      return;
    }
    if (command == 'pause' || command.contains('pause music') ||
        command.contains('থামাও') || command == 'বন্ধ কর') {
      await _player.pause();
      _feedback('Playback paused.');
      return;
    }
    if (command == 'resume' || command == 'continue music' || command == 'play music' || command == 'open music' || command == 'play my last song' || command == 'play my last track' || command.contains('শেষ গান চালাও') || command == 'গান চালাও') {
      if (command == 'play music' || command == 'open music') {
        _open(const MmsOnlineMusicScreen());
      } else {
        await _player.resume();
        _feedback('Playback resumed.');
      }
      return;
    }
    if (command.contains('next song') || command == 'next' || command.contains('পরের গান') || command.contains('পরবর্তী গান')) {
      await _player.next();
      _feedback('Skipped to the next track.');
      return;
    }
    if (command.contains('previous song') || command == 'previous' || command.contains('আগের গান')) {
      await _player.previous();
      _feedback('Returned to the previous track.');
      return;
    }
    if (command.startsWith('play ') || command.startsWith('গান চালাও ')) {
      final query = command.startsWith('play ')
        ? raw.trim().substring(5).trim()
        : raw.trim().substring('গান চালাও '.length).trim();
      if (query.isNotEmpty) {
        _open(MmsOnlineMusicScreen(initialQuery: query, autoPlayFirst: true));
        _feedback('Searching for $query and starting the first authorized playable result.');
        return;
      }
    }
    if (command.contains('open book') || command.contains('open ebook') ||
        command.contains('book library') || command.contains('বই খোলো') ||
        command.contains('বই খুলে দাও') || command.contains('ইবুক')) {
      _open(const MmsEbookLibraryScreen());
      _feedback('Opening your eBook library.');
      return;
    }
    if (command.contains('open movie') || command.contains('movies') ||
        command.contains('মুভি খোলো') || command.contains('সিনেমা খোলো')) {
      _open(const MmsVideoLibraryScreen()); return;
    }
    if (command.contains('open local videos') ||
        command.contains('my videos') ||
        command.contains('লোকাল ভিডিও') || command.contains('ভিডিও খোলো')) {
      _open(const MmsVideoLibraryScreen()); return;
    }
    if (command.contains('anime') || command.contains('অ্যানিমে')) { _open(const AnimeBrowserScreen()); return; }
    if (command.contains('visualizer') || command.contains('ভিজুয়ালাইজার')) { _open(const VisualizerPrototypeScreen()); return; }
    if (command.contains('equalizer') || command.contains('ইকুয়ালাইজার')) { _open(const MmsEqualizerScreen()); return; }
    if (command.contains('sound environment') || command.contains('surround') ||
        command.contains('সাউন্ড এনভায়রনমেন্ট')) {
      _open(const MmsSoundEnvironmentScreen()); return;
    }
    _feedback('I did not recognise that command. Try “play [song name]”, “pause”, “next song”, “open movies” or “open visualizer”.');
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  void _feedback(String message) {
    if (mounted) setState(() => _message = message);
  }

  @override
  void dispose() {
    _wakeMode = false;
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      title: const Text('HEY JUNO · VOICE ASSISTANT',
        style: TextStyle(fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF514C91), Color(0xFF202A52), Color(0xFF14213C)]),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(children: [
            const Icon(Icons.graphic_eq_rounded, color: Color(0xFF9FEAFF), size: 44),
            const SizedBox(height: 14),
            const Text('How can I help?', style: TextStyle(
              color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(_message, textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFDCE0FF), fontSize: 12, height: 1.5)),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: _toggleListening,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 92, height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _listening ? const Color(0xFFFF6D9C) : const Color(0xFF7A72D9),
                  boxShadow: [BoxShadow(
                    color: (_listening ? const Color(0xFFFF6D9C) : const Color(0xFF7A72D9)).withOpacity(.42),
                    blurRadius: _listening ? 30 : 18, spreadRadius: _listening ? 5 : 1)],
                ),
                child: Icon(_listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 12),
            Text(_listening ? 'HEY JUNO IS LISTENING · TAP TO STOP' : 'TAP TO ACTIVATE HEY JUNO',
              style: const TextStyle(color: Color(0xFF9FEAFF), fontSize: 10,
                letterSpacing: 1.4, fontWeight: FontWeight.w900)),
            if (_locales.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _localeId,
                dropdownColor: const Color(0xFF252D60),
                decoration: const InputDecoration(
                  labelText: 'Speech language',
                  labelStyle: TextStyle(color: Color(0xFFDCE0FF), fontSize: 11),
                ),
                style: const TextStyle(color: Colors.white, fontSize: 12),
                items: _locales.map((locale) => DropdownMenuItem(
                  value: locale.localeId,
                  child: Text(locale.name),
                )).toList(),
                onChanged: _listening ? null : (value) => setState(() => _localeId = value),
              ),
            ],
            if (_heard.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('“$_heard”', textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            ],
          ]),
        ),
        const SizedBox(height: 22),
        const Text('VOICE COMMANDS', style: TextStyle(
          color: Color(0xFFDCE0FF), fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...const [
          ('Wake Juno', '“Hey Juno” → Juno replies exactly “Yes bro.”'),
          ('Play a song', '“Play [song name]” or “Hey Juno, play [song name]”'),
          ('Playback', '“Pause”, “Stop music”, “Resume”, “Play my last song”, “Next song”, “Previous song”'),
          ('Books', '“Play my book”, “Resume my book”, “Start Night Radio”'),
          ('Open a section', '“Open movies”, “Open local videos”, “Open anime”, “Open visualizer”'),
          ('Audio tools', '“Open equalizer”, “Open sound environment”'),
        ].map((item) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.055),
            borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.$1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(item.$2, style: const TextStyle(color: Color(0xFFDCE0FF), fontSize: 10)),
          ]),
        )),
        const SizedBox(height: 8),
        const Text(
          'Wake phrase recognition is available while this screen is actively listening. This build does not keep an always-on microphone active in the background or while the phone is locked. Background playback controls are provided by Android MediaSession.',
          style: TextStyle(color: Color(0xFFDCE0FF), fontSize: 10, height: 1.5)),
      ],
    )),
  );
}
