import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  const MindSpaceReaderScreen({super.key, required this.bookTitle, required this.bookStructure, this.readingText});
  final String bookTitle;
  final String bookStructure;
  /// Supply only a verified and licensed edition. Null keeps narration disabled.
  final String? readingText;
  @override
  State<MindSpaceReaderScreen> createState() => _MindSpaceReaderScreenState();
}

class _MindSpaceReaderScreenState extends State<MindSpaceReaderScreen> {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _ambient = AudioPlayer();
  SharedPreferences? _prefs;
  Timer? _timer;
  int _remaining = 0, _sentence = 0, _charOffset = 0;
  double _rate = .42, _volume = 1, _ambientVolume = .16;
  String _ambientProfile = 'theta';
  bool _ambientEnabled = true;
  String _language = 'en-US';
  bool _playing = false, _bookmark = false, _ready = false;
  String? _error;
  String get _key => 'mindspace.' + widget.bookTitle;
  List<String> get _parts => (widget.readingText ?? '').split(RegExp(r'(?<=[.!?।])\s+')).where((s) => s.trim().isNotEmpty).toList();

  @override
  void initState() { super.initState(); _init(); }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    _sentence = _prefs?.getInt(_key + '.sentence') ?? 0;
    _charOffset = _prefs?.getInt(_key + '.char') ?? 0;
    await _ambient.setAudioSource(_AmbientToneSource(_ambientProfile));
    await _ambient.setLoopMode(LoopMode.one);
    await _ambient.setVolume(_ambientVolume);
    await _tts.awaitSpeakCompletion(true);
    await _tts.setSpeechRate(_rate);
    await _tts.setVolume(_volume);
    _tts.setProgressHandler((String text, int start, int end, String word) {
      _charOffset = end;
      _save();
    });
    _tts.setErrorHandler((message) {
      if (mounted) setState(() { _playing = false; _error = message.toString(); });
    });
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _save() async {
    await _prefs?.setInt(_key + '.sentence', _sentence);
    await _prefs?.setInt(_key + '.char', _charOffset);
  }

  Future<void> _listen() async {
    if (!_ready || widget.readingText == null || _parts.isEmpty || _remaining <= 0) return;
    if (_sentence >= _parts.length) { _sentence = 0; _charOffset = 0; }
    setState(() { _playing = true; _bookmark = false; _error = null; });
    if (_ambientEnabled) { try { await _ambient.play(); } catch (_) { if (mounted) setState(() => _error = 'Ambient audio could not start on this device.'); } }
    while (_playing && _sentence < _parts.length && _remaining > 0) {
      final full = _parts[_sentence];
      final offset = _charOffset.clamp(0, full.length);
      final segment = full.substring(offset).trimLeft();
      final segmentBaseOffset = full.length - segment.length;
      if (segment.isNotEmpty) {
        try {
          await _tts.setLanguage(_language);
          _tts.setProgressHandler((String text, int start, int end, String word) {
            _charOffset = (segmentBaseOffset + end).clamp(0, full.length);
            _save();
          });
          await _tts.speak(segment);
        } catch (e) { _error = e.toString(); break; }
      }
      if (!_playing) break;
      _sentence++;
      _charOffset = 0;
      await _save();
    }
    if (mounted && _sentence >= _parts.length) {
      setState(() { _playing = false; _bookmark = true; _remaining = 0; });
      _timer?.cancel();
    }
  }

  Future<void> _pause({bool expired = false}) async {
    _playing = false;
    await _tts.stop();
    await _ambient.pause();
    await _save();
    if (mounted) setState(() { _bookmark = true; if (expired) _remaining = 0; });
  }

  void _startTimer(int minutes) {
    _timer?.cancel();
    setState(() { _remaining = minutes * 60; _bookmark = false; });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remaining <= 1) { t.cancel(); _pause(expired: true); }
      else { setState(() => _remaining--); }
    });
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
    if (enabled && _playing) { await _ambient.setVolume(_ambientVolume); await _ambient.play(); }
    else { await _ambient.pause(); }
  }

  Future<void> _chooseTimer() async {
    final m = await showModalBottomSheet<int>(
      context: context, backgroundColor: const Color(0xFF252947),
      builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(18), child: Text('Sleep timer', style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800))),
        for (final n in [15, 30, 60, 120])
          ListTile(title: Text(n < 60 ? '$n minutes' : (n ~/ 60).toString() + ' hour' + (n == 60 ? '' : 's'), style: const TextStyle(color: _ink)), onTap: () => Navigator.pop(c, n)),
        ListTile(
          leading: const Icon(Icons.edit_outlined, color: _ink),
          title: const Text('Custom duration', style: TextStyle(color: _ink)),
          onTap: () => Navigator.pop(c, -1),
        ),
      ])),
    );
    if (m == -1 && mounted) {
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
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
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
    } else if (m != null && m > 0) {
      _startTimer(m);
    }
  }

  @override
  void dispose() { _timer?.cancel(); _tts.stop(); _ambient.dispose(); super.dispose(); }
  String _clock(int s) => (s ~/ 60).toString() + ':' + (s % 60).toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final available = widget.readingText != null && widget.readingText!.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: const Color(0xFF11152D),
      body: SafeArea(child: Column(children: [
        Row(children: [
          IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ink)),
          const Expanded(child: Text('MIND SPACE · NIGHT RADIO', style: TextStyle(color: _muted, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w800))),
          const Padding(padding: EdgeInsets.only(right: 18), child: Icon(Icons.nights_stay_rounded, color: Color(0xFFE7D5A6))),
        ]),
        Expanded(child: ListView(padding: const EdgeInsets.all(22), children: [
          Text(widget.bookTitle, textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontSize: 27, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          Text(widget.bookStructure, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 30),
          SizedBox(height: 220, child: Stack(alignment: Alignment.center, children: [
            Container(width: 290, height: 185, decoration: BoxDecoration(color: const Color(0xFF624631), borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 14))])),
            Row(mainAxisSize: MainAxisSize.min, children: [_page(), _page()]),
            AnimatedPositioned(duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic,
              top: _bookmark ? 80 : 5, right: _bookmark ? 83 : 44,
              child: Container(width: 34, height: 112, decoration: const BoxDecoration(color: _paper, borderRadius: BorderRadius.vertical(bottom: Radius.circular(5)), boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 8)]),
                child: const Align(alignment: Alignment.bottomCenter, child: Icon(Icons.bookmark_rounded, color: Color(0xFF9A6846)))),
            ),
          ])),
          const SizedBox(height: 25),
          if (!available)
            Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white.withOpacity(.07), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withOpacity(.12))),
              child: const Column(children: [
                Icon(Icons.verified_user_outlined, color: Color(0xFFE7D5A6), size: 28),
                SizedBox(height: 9),
                Text('Verified reading edition pending', style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
                SizedBox(height: 7),
                Text('This book will become playable after its text edition and translation rights are verified. The reading screen will not invent or substitute scripture text.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 11, height: 1.5)),
              ]))
          else ...[
            DropdownButtonFormField<String>(
              value: _language, dropdownColor: const Color(0xFF252947),
              decoration: const InputDecoration(labelText: 'Narration language', labelStyle: TextStyle(color: _muted)),
              style: const TextStyle(color: _ink),
              items: const [
                DropdownMenuItem(value: 'en-US', child: Text('English')),
                DropdownMenuItem(value: 'bn-BD', child: Text('বাংলা')),
                DropdownMenuItem(value: 'hi-IN', child: Text('हिन्दी')),
              ],
              onChanged: (v) async { if (v == null) return; setState(() => _language = v); if (_playing) { await _pause(); _listen(); } },
            ),
            _slider('Voice volume', _volume, (v) async { setState(() => _volume = v); await _tts.setVolume(v); }),
            _slider('Reading speed', _rate, (v) async { setState(() => _rate = v); await _tts.setSpeechRate(v); }, min: .25, max: .7),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.06), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(.10))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(child: Text('NIGHT RADIO · AMBIENCE', style: TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1))),
                  Switch(value: _ambientEnabled, onChanged: _toggleAmbient),
                ]),
                DropdownButtonFormField<String>(
                  value: _ambientProfile,
                  dropdownColor: const Color(0xFF252947),
                  decoration: const InputDecoration(labelText: 'Sound atmosphere', labelStyle: TextStyle(color: _muted)),
                  style: const TextStyle(color: _ink),
                  items: const [
                    DropdownMenuItem(value: 'delta', child: Text('Deep calm')),
                    DropdownMenuItem(value: 'theta', child: Text('Dreamlike')),
                    DropdownMenuItem(value: 'alpha', child: Text('Open focus')),
                  ],
                  onChanged: (v) { if (v != null) _setAmbientProfile(v); },
                ),
                _slider('Ambient volume', _ambientVolume, (v) async {
                  setState(() => _ambientVolume = v);
                  await _ambient.setVolume(v);
                }, min: 0, max: .35),
                const Text('Original soft ambient tones. Not a medical or brainwave treatment.', style: TextStyle(color: _muted, fontSize: 10)),
              ]),
            ),
            const SizedBox(height: 12),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: _chooseTimer, icon: const Icon(Icons.timer_outlined), label: Text(_remaining > 0 ? 'Timer ' + _clock(_remaining) : 'Set timer'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton.icon(
                onPressed: !_ready ? null : (_playing ? _pause : (_remaining > 0 ? _listen : _chooseTimer)),
                icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded), label: Text(_playing ? 'Pause' : 'Listen'),
              )),
            ]),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB7B7), fontSize: 11))),
          ],
        ])),
      ])),
    );
  }

  Widget _page() => Container(width: 139, height: 172, padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: _paper, border: Border.all(color: const Color(0xFFBDA783)), borderRadius: BorderRadius.circular(5)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(height: 3, width: 55, color: const Color(0xFFB49A75)),
      const SizedBox(height: 14),
      for (int i = 0; i < 6; i++) Padding(padding: const EdgeInsets.only(bottom: 9), child: Container(height: 2, width: i.isEven ? 105 : 88, color: const Color(0xFFBDAF96))),
    ]),
  );

  Widget _slider(String label, double value, ValueChanged<double> change, {double min = 0, double max = 1}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(label, style: const TextStyle(color: _muted, fontSize: 12))), Text((value * 100).round().toString() + '%', style: const TextStyle(color: _ink, fontSize: 11))]),
    Slider(value: value.clamp(min, max), min: min, max: max, onChanged: change),
  ]);
}
