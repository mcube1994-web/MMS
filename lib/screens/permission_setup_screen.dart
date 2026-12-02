import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../audio/mms_permissions_bridge.dart';

import '../audio/mms_permissions_bridge.dart';

class MmsPermissionSetupScreen extends StatefulWidget {
  const MmsPermissionSetupScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<MmsPermissionSetupScreen> createState() => _MmsPermissionSetupScreenState();
}

class _MmsPermissionSetupScreenState extends State<MmsPermissionSetupScreen> {
  final _permissions = MmsPermissionsBridge();
  int _step = 0;
  bool _busy = false;
  String? _error;
  final Map<int, String> _statuses = {};

  static const _steps = <(String, String, IconData)>[
    ('Location', 'Optional location helps MMS match the animated wallpaper to local weather and daylight. You can still choose a city manually.', Icons.location_on_rounded),
    ('Music & media', 'Allows MMS to scan audio files you choose to play from your device. MMS does not need all-files access.', Icons.library_music_rounded),
    ('Microphone', 'Used only when you activate Hey Joy voice commands. MMS does not keep an always-on microphone active.', Icons.mic_rounded),
    ('Notifications', 'Shows playback controls and listening status on the lock screen and notification shade.', Icons.notifications_active_rounded),
  ];

  Future<MmsPermissionResult> _requestLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Location Services are off. You can enable them later in Settings.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    final granted = permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever;
    return MmsPermissionResult(
      granted: granted,
      permanentlyDenied: permission == LocationPermission.deniedForever,
    );
  }

  Future<void> _requestCurrent() async {
    if (_step >= _steps.length || _busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = switch (_step) {
        0 => await _requestLocation(),
        1 => await _permissions.requestMediaAccess(),
        2 => await _permissions.requestMicrophone(),
        3 => await _permissions.requestNotifications(),
        _ => const MmsPermissionResult(granted: false, permanentlyDenied: false),
      };
      if (!mounted) return;
      setState(() {
        _statuses[_step] = result.granted ? 'granted' : (result.permanentlyDenied ? 'permanent' : 'denied');
        _busy = false;
        _step++;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Bad state: ', '');
        _busy = false;
      });
    }
  }

  void _skipCurrent() {
    if (_step >= _steps.length || _busy) return;
    setState(() {
      _statuses[_step] = 'skipped';
      _step++;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final complete = _step >= _steps.length;
    final current = complete ? null : _steps[_step];
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 34, 22, 28),
        children: [
          const Icon(Icons.graphic_eq_rounded, color: Color(0xFF9FEAFF), size: 42),
          const SizedBox(height: 16),
          const Text('WELCOME TO MMS', style: TextStyle(
            color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          const Text('A few optional permissions help your music, wallpaper and voice controls work as intended.',
            style: TextStyle(color: Color(0xFFDCE0FF), fontSize: 12, height: 1.55)),
          const SizedBox(height: 24),
          ...List.generate(_steps.length, (index) {
            final item = _steps[index];
            final isCurrent = index == _step;
            final status = _statuses[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isCurrent ? const Color(0xFF303663) : Colors.white.withOpacity(.045),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: isCurrent ? const Color(0xFF9C8AFF) : Colors.white12),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(item.$3, color: const Color(0xFFBBAEFF), size: 22),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(item.$2, style: const TextStyle(color: Color(0xFFDCE0FF), fontSize: 10, height: 1.45)),
                  if (status != null) Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      status == 'granted' ? 'Granted' :
                      status == 'permanent' ? 'Permanently denied · requires Settings' :
                      status == 'denied' ? 'Denied · can be requested again' : 'Not asked · skipped',
                      style: TextStyle(
                        color: status == 'granted' ? const Color(0xFF8DE7C1) :
                          (status == 'permanent' || status == 'denied') ? const Color(0xFFFFD28D) : const Color(0xFFDCE0FF),
                        fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                  if (status == 'permanent') Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: Geolocator.openAppSettings,
                      child: const Text('Open Android Settings'),
                    ),
                  ),
                  if (isCurrent) ...[
                    const SizedBox(height: 9),
                    if (_error != null) Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB8B8), fontSize: 10)),
                    ),
                    Wrap(spacing: 8, children: [
                      FilledButton(
                        onPressed: _busy ? null : _requestCurrent,
                        child: Text(_busy ? 'Please wait…' : 'Allow'),
                      ),
                      TextButton(onPressed: _busy ? null : _skipCurrent,
                        child: const Text('Not now')),
                    ]),
                  ],
                ])),
                if (status == 'granted') const Icon(Icons.check_circle_rounded, color: Color(0xFF8DE7C1), size: 18),
              ]),
            );
          }),
          if (complete) ...[
            const SizedBox(height: 8),
            const Text('You are ready to explore MMS. Any skipped permission can be enabled later in Android Settings.',
              style: TextStyle(color: Color(0xFFDCE0FF), fontSize: 12, height: 1.5)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: widget.onComplete,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Continue to MMS'),
            ),
          ],
          const SizedBox(height: 10),
          const Text('MMS stays usable when permissions are denied: weather falls back to a selected city or ambient scene, music access can be enabled later, voice can remain manual, and notification controls depend on Android permission.',
            style: TextStyle(color: Color(0xFFDCE0FF), fontSize: 9, height: 1.5)),
        ],
      )),
    );
  }
}
