import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import '../audio/mms_ebook_repository.dart';

class MmsEbookReaderScreen extends StatefulWidget {
  const MmsEbookReaderScreen({super.key, required this.book, required this.text});
  final MmsEbook book;
  final String text;
  @override
  State<MmsEbookReaderScreen> createState() => _MmsEbookReaderScreenState();
}
class _MmsEbookReaderScreenState extends State<MmsEbookReaderScreen> {
  final _tts = FlutterTts();
  final _ambience = AudioPlayer();
  Timer? _sleep;
  String _language = 'en-US', _sound = 'rain';
  bool _speaking = false, _ready = false, _ambienceOn = true, _stopping = false;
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
      await _tts.setSpeechRate(.43);
      await _tts.setPitch(.92);
      await _tts.setVolume(1);
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage(_language);
      _tts.setCompletionHandler(() { if (mounted && !_stopping) setState(() => _speaking = false); });
      _tts.setCancelHandler(() { if (mounted) setState(() => _speaking = false); });
      _tts.setErrorHandler((_) { if (mounted) setState(() => _speaking = false); });
      await _loadSound();
      if (mounted) setState(() => _ready = true);
    } catch (_) { if (mounted) setState(() => _ready = false); }
  }
  Future<void> _loadSound() async {
    await _ambience.setAudioSource(_AmbientSource(_sound));
    await _ambience.setLoopMode(LoopMode.one);
    await _ambience.setVolume(_volume);
  }
  List<String> _splitText() {
    final sentences = widget.text.replaceAll('\r', '').split(RegExp(r'(?<=[.!?।॥…])\s+'));
    final out = <String>[];
    var current = '';
    for (final raw in sentences) {
      final sentence = raw.trim();
      if (sentence.isEmpty) continue;
      if (current.length + sentence.length > 1800 && current.isNotEmpty) {
        out.add(current); current = '';
      }
      if (sentence.length > 1800) {
        for (var i = 0; i < sentence.length; i += 1500) {
          out.add(sentence.substring(i, math.min(i + 1500, sentence.length)));
        }
      } else { current = current.isEmpty ? sentence : current + ' ' + sentence; }
    }
    if (current.isNotEmpty) out.add(current);
    return out;
  }
  Future<void> _speak() async {
    if (!_ready) { _toast('এই ভাষার voice ফোনে ইনস্টল নেই।'); return; }
    _stopping = false;
    _sleep?.cancel();
    setState(() => _speaking = true);
    try {
      await _tts.setLanguage(_language);
      if (_ambienceOn) await _ambience.play();
      for (final part in _splitText()) {
        if (_stopping || !mounted) break;
        await _tts.speak(part);
        if (_stopping || !mounted) break;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    } catch (_) { _toast('Narration চালু হয়নি। ফোনের voice package পরীক্ষা করুন।'); }
    if (mounted) setState(() => _speaking = false);
  }
  Future<void> _pause() async {
    _stopping = true;
    await _tts.stop();
    await _ambience.setVolume(0);
    await _ambience.pause();
    await _ambience.setVolume(_volume);
    if (mounted) setState(() => _speaking = false);
  }
  void _toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
  void _setTimer(int minutes) {
    _sleep?.cancel();
    setState(() => _sleepMinutes = minutes);
    if (minutes > 0) {
      _sleep = Timer(Duration(minutes: minutes), () async {
        await _pause();
        if (mounted) { setState(() => _sleepMinutes = 0); _toast('Night Radio বন্ধ। MMS খোলা থাকবে।'); }
      });
    }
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
    if (value != null) _setTimer(value);
  }
  @override
  void dispose() {
    _sleep?.cancel(); _stopping = true; _tts.stop(); _ambience.dispose(); super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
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
                try { await _tts.setLanguage(v); _ready = true; } catch (_) { _ready = false; }
                if (mounted) setState(() {});
              }),
            IconButton(onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(14, 30).toDouble()),
              icon: const Icon(Icons.text_decrease, color: Colors.white)),
            IconButton(onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(14, 30).toDouble()),
              icon: const Icon(Icons.text_increase, color: Colors.white)),
          ]),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _speaking ? _pause : _speak,
              icon: Icon(_speaking ? Icons.pause : Icons.play_arrow),
              label: Text(_speaking ? 'Pause story' : 'Read aloud'))),
            const SizedBox(width: 8),
            OutlinedButton.icon(onPressed: _chooseTimer, icon: const Icon(Icons.bedtime),
              label: Text(_sleepMinutes > 0 ? '$_sleepMinutes min' : 'Sleep timer')),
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
          const Text('Sleep timer pauses narration and ambience only; MMS stays open. Voice character depends on the installed language voice.',
            style: TextStyle(color: Colors.white54, fontSize: 9, height: 1.4)),
        ]))),
    ]),
  );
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
        (mode == 'wind' ? math.sin(2 * math.pi * .09 * t) * .11 : 0.0);
      final l = (noise * (mode == 'rain' ? .10 : .065) + low * .12 + tone) * swell;
      final r = (noise * (mode == 'rain' ? .095 : .062) + low * .115 + tone * .97) * swell;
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
