import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class HeyJoyButton extends StatefulWidget {
  const HeyJoyButton({super.key, this.onCommand});
  final Future<String?> Function(String command)? onCommand;
  @override
  State<HeyJoyButton> createState() => _HeyJoyButtonState();
}

class _HeyJoyButtonState extends State<HeyJoyButton> {
  final stt.SpeechToText speech = stt.SpeechToText();
  bool listening = false;

  Future<void> listen() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }
    final ok = await speech.initialize(
      onStatus: (s) { if (mounted) setState(() => listening = s == 'listening'); },
      onError: (_) { if (mounted) setState(() => listening = false); },
    );
    if (!ok) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone or speech recognition is unavailable.')));
      return;
    }
    if (mounted) setState(() => listening = true);
    await speech.listen(
      localeId: 'en_US',
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      onResult: (result) async {
        if (!result.finalResult || !mounted) return;
        final command = result.recognizedWords.toLowerCase();
        String reply;
        if (command.contains('hey joy')) {
          reply = 'Yes bro.';
        } else if (widget.onCommand != null) {
          reply = await widget.onCommand!(command) ?? 'Command received.';
        } else if (command.contains('play')) {
          reply = 'Open Online Music to control playback with Joy.';
        } else {
          reply = 'I heard: ${result.recognizedWords}. Open Online Music for playback commands.';
        }
        if (mounted) {
          setState(() => listening = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(reply)));
        }
      },
    );
  }

  @override
  void dispose() { speech.stop(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    heroTag: 'hey-joy',
    onPressed: listen,
    backgroundColor: const Color(0xFF1D3550),
    foregroundColor: Colors.white,
    icon: Icon(listening ? Icons.mic : Icons.mic_none_rounded, color: const Color(0xFFE7CB93)),
    label: Text(listening ? 'Joy is listening' : 'Hey Joy'),
  );
}
