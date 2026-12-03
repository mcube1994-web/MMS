import 'dart:async';

import 'package:flutter/material.dart';

import '../audio/mms_playback_bridge.dart';

const _settingsInk = Color(0xFFF9F8FF);
const _settingsMuted = Color(0xFFDCE0FF);

class MmsSettingsScreen extends StatefulWidget {
  const MmsSettingsScreen({super.key});

  @override
  State<MmsSettingsScreen> createState() => _MmsSettingsScreenState();
}

class _MmsSettingsScreenState extends State<MmsSettingsScreen> {
  final MmsPlaybackBridge _player = MmsPlaybackBridge();
  Timer? _ticker;
  Duration? _remaining;
  int _minutes = 30;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadTimer();
  }

  Future<void> _loadTimer() async {
    try {
      final value = await _player.getSleepTimerRemaining();
      if (!mounted) return;
      if (value != null && value > Duration.zero) {
        _startTicker(value);
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not read the current timer: $error');
    }
  }

  void _startTicker(Duration duration) {
    _ticker?.cancel();
    final deadline = DateTime.now().add(duration);
    setState(() {
      _remaining = duration;
      _message = 'Playback will pause when this timer reaches zero.';
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final value = deadline.difference(DateTime.now());
      if (value <= Duration.zero) {
        timer.cancel();
        if (!mounted) return;
        setState(() {
          _remaining = null;
          _message = 'Listening timer finished. Playback was paused and the queue was kept.';
        });
      } else if (mounted) {
        setState(() => _remaining = value);
      }
    });
  }

  String _format(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  Future<void> _startTimer() async {
    setState(() { _busy = true; _message = null; });
    try {
      final actual = await _player.setSleepTimer(Duration(minutes: _minutes));
      if (mounted) _startTicker(actual);
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Start a song in MMS first, then set the listening timer. ($error)');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelTimer() async {
    setState(() { _busy = true; _message = null; });
    try {
      await _player.cancelSleepTimer();
      _ticker?.cancel();
      if (mounted) setState(() {
        _remaining = null;
        _message = 'Listening timer cancelled. Playback will continue normally.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not cancel the timer: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: _settingsInk,
      elevation: 0,
      title: const Text('SETTINGS',
        style: TextStyle(fontSize: 13, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [Color(0xFF524E9B), Color(0xFF252D60)],
              ),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.bedtime_rounded, color: Color(0xFF9FEAFF)),
                SizedBox(width: 10),
                Text('PLAYBACK SETTINGS',
                  style: TextStyle(color: _settingsInk, fontWeight: FontWeight.w900, letterSpacing: .8)),
              ]),
              const SizedBox(height: 18),
              const Text('LISTENING TIMER',
                style: TextStyle(color: _settingsInk, fontWeight: FontWeight.w800, fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                _remaining == null
                    ? 'Choose how long MMS should keep playing before it pauses.'
                    : 'Active · pauses in ${_format(_remaining!)}',
                style: const TextStyle(color: _settingsMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(children: [
                const Expanded(child: Text('Timer duration',
                  style: TextStyle(color: _settingsInk, fontWeight: FontWeight.w700))),
                Text('$_minutes min',
                  style: const TextStyle(color: Color(0xFF9FEAFF), fontWeight: FontWeight.w900)),
              ]),
              Slider(
                value: _minutes.toDouble(),
                min: 15,
                max: 120,
                divisions: 21,
                activeColor: const Color(0xFF168BFF),
                onChanged: _busy ? null : (value) => setState(() => _minutes = value.round()),
              ),
              const Text('At zero, playback pauses and your current position and queue are kept. MMS stays open; your phone is not turned off.',
                style: TextStyle(color: _settingsMuted, fontSize: 11, height: 1.45)),
              const SizedBox(height: 15),
              Row(children: [
                Expanded(child: FilledButton.icon(
                  onPressed: _busy ? null : _startTimer,
                  icon: const Icon(Icons.timer_rounded),
                  label: Text(_remaining == null ? 'Start timer' : 'Reset timer'),
                )),
                if (_remaining != null) ...[
                  const SizedBox(width: 9),
                  OutlinedButton(
                    onPressed: _busy ? null : _cancelTimer,
                    child: const Text('Cancel'),
                  ),
                ],
              ]),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(_message!, style: const TextStyle(color: _settingsMuted, fontSize: 11)),
              ],
            ]),
          ),
        ],
      ),
    ),
  );
}
