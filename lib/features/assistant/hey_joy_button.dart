import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

/// Removes the wake phrase while preserving the actual command that follows it.
/// Returns null when the utterance did not contain the wake phrase.
String? commandAfterHeyJoy(String utterance) {
  final normalized = utterance
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[.!?]+$'), '')
      .trim();
  final match = RegExp(r'^hey\s+joy(?:[,.!?]\s*|\s+|$)').firstMatch(normalized);
  if (match == null) return null;
  return normalized.substring(match.end).trim();
}

class HeyJoyButton extends StatefulWidget {
  const HeyJoyButton({super.key, this.onCommand});
  final Future<String?> Function(String command)? onCommand;

  @override
  State<HeyJoyButton> createState() => _HeyJoyButtonState();
}

class _HeyJoyButtonState extends State<HeyJoyButton> {
  final stt.SpeechToText speech = stt.SpeechToText();
  bool listening = false;

  Future<bool> _requestMicrophonePermission() async {
    var permission = await Permission.microphone.status;
    if (permission.isDenied) {
      permission = await Permission.microphone.request();
    }
    if (permission.isGranted || permission.isLimited) return true;
    if (!mounted) return false;

    final permanentlyDenied = permission.isPermanentlyDenied || permission.isRestricted;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          permanentlyDenied
              ? 'Microphone access is blocked. Allow it in Android Settings to use Hey Joy.'
              : 'Microphone permission is needed for tap-to-talk.',
        ),
        action: permanentlyDenied
            ? SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              )
            : null,
      ),
    );
    return false;
  }

  Future<void> listen() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }

    if (!await _requestMicrophonePermission()) return;

    final ok = await speech.initialize(
      onStatus: (status) {
        if (mounted) setState(() => listening = status == 'listening');
      },
      onError: (_) {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone or speech recognition is unavailable.'),
          ),
        );
      }
      return;
    }

    if (mounted) setState(() => listening = true);
    await speech.listen(
      localeId: 'en_US',
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      onResult: (result) async {
        if (!result.finalResult || !mounted) return;

        final recognized = result.recognizedWords.toLowerCase().trim();
        final wakeCommand = commandAfterHeyJoy(recognized);
        final command = wakeCommand ?? recognized;
        String reply;

        if (wakeCommand != null && command.isEmpty) {
          reply = 'Yes bro. What would you like me to do?';
        } else if (command.contains('download') &&
            command.contains('mahabharata')) {
          reply = 'Mahabharata download is not available yet. I will not mark a book as downloaded until a complete, authorized edition is verified and saved.';
        } else if (widget.onCommand != null) {
          // Pass the command after “Hey Joy”, so the wake phrase cannot swallow
          // commands such as “Hey Joy, play” or “Hey Joy, pause”.
          reply = await widget.onCommand!(command) ?? 'Command received.';
        } else if (command.contains('play') ||
            command.contains('pause') ||
            command.contains('next') ||
            command.contains('previous') ||
            command.contains('stop')) {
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
  void dispose() {
    speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
        heroTag: 'hey-joy',
        onPressed: listen,
        backgroundColor: const Color(0xFF1D3550),
        foregroundColor: Colors.white,
        icon: Icon(
          listening ? Icons.mic : Icons.mic_none_rounded,
          color: const Color(0xFFE7CB93),
        ),
        label: Text(listening ? 'Joy is listening' : 'Hey Joy'),
      );
}
