import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bubbleInk = Color(0xFFF9F7FF);
const _bubbleMuted = Color(0xFFD7D7F2);
const _assistiveChannel = MethodChannel('com.mms/assistive_touch');

class _LaunchableApp {
  const _LaunchableApp({required this.packageName, required this.label});
  final String packageName;
  final String label;

  factory _LaunchableApp.fromMap(Map<dynamic, dynamic> value) => _LaunchableApp(
    packageName: value['packageName'] as String,
    label: value['label'] as String,
  );
}

class QuickBubbleSettingsScreen extends StatefulWidget {
  const QuickBubbleSettingsScreen({super.key});
  @override
  State<QuickBubbleSettingsScreen> createState() => _QuickBubbleSettingsScreenState();
}

class _QuickBubbleSettingsScreenState extends State<QuickBubbleSettingsScreen>
    with WidgetsBindingObserver {
  bool _enabled = false;
  bool _hasPermission = false;
  bool _loading = true;
  bool _saving = false;
  bool _pendingEnable = false;
  List<_LaunchableApp> _apps = const [];
  Set<String> _selected = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshPermissionAndService();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final results = await Future.wait<dynamic>([
        _assistiveChannel.invokeMethod<bool>('hasOverlayPermission'),
        _assistiveChannel.invokeMethod<List<dynamic>>('getLaunchableApps'),
        _assistiveChannel.invokeMethod<List<dynamic>>('getSelectedApps'),
      ]);
      if (!mounted) return;
      _hasPermission = results[0] == true;
      _apps = (results[1] as List<dynamic>)
          .whereType<Map<dynamic, dynamic>>()
          .map(_LaunchableApp.fromMap).toList();
      _selected = (results[2] as List<dynamic>).whereType<String>().toSet();
      _enabled = prefs.getBool('mms_assistive_overlay_enabled') ?? false;
      if (_enabled && _hasPermission) {
        await _assistiveChannel.invokeMethod<bool>('startOverlay');
      } else if (_enabled && !_hasPermission) {
        await _assistiveChannel.invokeMethod<bool>('stopOverlay');
        _enabled = false;
        await prefs.setBool('mms_assistive_overlay_enabled', false);
      }
    } on PlatformException catch (error) {
      _showMessage(error.message ?? 'Assistive Touch is unavailable on this device.');
    } catch (_) {
      _showMessage('Could not load the installed app list.');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refreshPermissionAndService() async {
    final allowed = await _assistiveChannel.invokeMethod<bool>('hasOverlayPermission') ?? false;
    if (!mounted) return;
    setState(() => _hasPermission = allowed);
    if (allowed && (_enabled || _pendingEnable)) {
      await _assistiveChannel.invokeMethod<bool>('startOverlay');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mms_assistive_overlay_enabled', true);
      if (mounted) setState(() {
        _enabled = true;
        _pendingEnable = false;
      });
    } else if (!allowed && _enabled) {
      await _assistiveChannel.invokeMethod<bool>('stopOverlay');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mms_assistive_overlay_enabled', false);
      if (mounted) setState(() => _enabled = false);
    }
  }

  Future<void> _setEnabled(bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (value) {
        final allowed = await _assistiveChannel.invokeMethod<bool>('hasOverlayPermission') ?? false;
        if (!allowed) {
          _pendingEnable = true;
          await _assistiveChannel.invokeMethod<bool>('requestOverlayPermission');
          _showMessage('Allow “Display over other apps”, then return to MMS.');
          return;
        }
        await _assistiveChannel.invokeMethod<bool>('startOverlay');
      } else {
        await _assistiveChannel.invokeMethod<bool>('stopOverlay');
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mms_assistive_overlay_enabled', value);
      if (mounted) setState(() {
        _enabled = value;
        _hasPermission = value ? true : _hasPermission;
      });
    } on PlatformException catch (error) {
      _showMessage(error.message ?? 'Could not change Assistive Touch.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleApp(String packageName, bool checked) async {
    final next = {..._selected};
    if (checked) {
      if (next.length >= 30) {
        _showMessage('You can select up to 30 app shortcuts.');
        return;
      }
      next.add(packageName);
    } else {
      next.remove(packageName);
    }
    try {
      final saved = await _assistiveChannel.invokeMethod<List<dynamic>>(
        'setSelectedApps', {'packages': next.toList()},
      );
      if (mounted) setState(() => _selected = (saved ?? const []).whereType<String>().toSet());
    } on PlatformException catch (error) {
      _showMessage(error.message ?? 'Could not save app shortcuts.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: _bubbleInk,
      elevation: 0,
      title: const Text('ASSISTIVE TOUCH', style: TextStyle(
        fontSize: 13, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(
      child: _loading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFBDA8FF)))
        : ListView(padding: const EdgeInsets.all(20), children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF454477), Color(0xFF202744)]),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.touch_app_rounded, color: Colors.white, size: 34),
              const SizedBox(height: 12),
              const Text('A shortcut bubble above your apps', style: TextStyle(
                color: _bubbleInk, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'An almost invisible strip at the screen edge reveals a small white bubble when tapped. Tap the bubble to open your chosen app shortcuts.',
                style: TextStyle(color: _bubbleMuted, fontSize: 12, height: 1.55)),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _enabled,
                onChanged: _saving ? null : _setEnabled,
                title: const Text('Enable Assistive Touch', style: TextStyle(
                  color: _bubbleInk, fontWeight: FontWeight.w700, fontSize: 13)),
                subtitle: Text(
                  _hasPermission ? 'Overlay permission granted' : 'Requires “Display over other apps” permission',
                  style: const TextStyle(color: _bubbleMuted, fontSize: 11)),
              ),
              if (!_hasPermission)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () async {
                      await _assistiveChannel.invokeMethod<bool>('requestOverlayPermission');
                    },
                    child: const Text('Grant overlay permission'),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 20),
          Row(children: [
            const Expanded(child: Text('CHOOSE YOUR APP SHORTCUTS', style: TextStyle(
              color: _bubbleMuted, letterSpacing: 1.2, fontSize: 10, fontWeight: FontWeight.w800))),
            Text('${_selected.length}/30', style: const TextStyle(color: _bubbleMuted, fontSize: 11)),
          ]),
          const SizedBox(height: 8),
          if (_apps.isEmpty)
            const Text('No launchable apps were found.', style: TextStyle(color: _bubbleMuted))
          else
            ..._apps.map((app) => CheckboxListTile(
              value: _selected.contains(app.packageName),
              onChanged: (checked) => _toggleApp(app.packageName, checked == true),
              activeColor: const Color(0xFF9B82FF),
              checkColor: Colors.white,
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(app.label, style: const TextStyle(color: _bubbleInk, fontSize: 13)),
              subtitle: Text(app.packageName, style: const TextStyle(color: _bubbleMuted, fontSize: 9)),
            )),
          const SizedBox(height: 12),
          const Text(
            'Privacy: MMS only responds to touches on its narrow edge handle. It does not use AccessibilityService, read other apps’ screens, or monitor unrelated UI. The overlay can be switched off here at any time.',
            style: TextStyle(color: _bubbleMuted, fontSize: 11, height: 1.5)),
        ]),
    ),
  );
}
