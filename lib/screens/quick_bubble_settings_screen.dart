import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _ink = Color(0xFFF9F7FF);
const _muted = Color(0xFFD7D7F2);

class QuickBubbleSettingsScreen extends StatefulWidget {
  const QuickBubbleSettingsScreen({super.key});
  @override
  State<QuickBubbleSettingsScreen> createState() => _QuickBubbleSettingsScreenState();
}

class _QuickBubbleSettingsScreenState extends State<QuickBubbleSettingsScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.mms/quick_bubble');
  List<Map<String, String>> _apps = const [];
  String? _selectedPackage;
  String? _selectedLabel;
  bool _permission = false, _enabled = false, _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final permission = await _channel.invokeMethod<bool>('hasPermission') ?? false;
      final status = await _channel.invokeMapMethod<Object?, Object?>('getStatus') ?? const {};
      final rawApps = await _channel.invokeListMethod<Object?>('listLaunchableApps') ?? const [];
      final apps = rawApps.whereType<Map>().map((row) => {
        'packageName': row['packageName']?.toString() ?? '',
        'label': row['label']?.toString() ?? 'Installed app',
      }).where((row) => row['packageName']!.isNotEmpty).toList();
      if (!mounted) return;
      setState(() {
        _permission = permission;
        _enabled = status['enabled'] == true;
        _selectedPackage = status['packageName']?.toString();
        _apps = apps;
        _selectedLabel = apps.any((app) => app['packageName'] == _selectedPackage)
            ? apps.firstWhere((app) => app['packageName'] == _selectedPackage)['label']
            : null;
        _loading = false;
        _error = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = error.message ?? 'Could not read quick bubble settings.'; });
    }
  }

  Future<void> _requestPermission() async {
    try {
      await _channel.invokeMethod<bool>('requestPermission');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enable “Display over other apps” for MMS, then return here.')));
      }
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _chooseApp(String packageName, String label) async {
    if (!_permission) {
      await _requestPermission();
      return;
    }
    try {
      await _channel.invokeMethod<bool>('start', {'packageName': packageName});
      if (!mounted) return;
      setState(() {
        _selectedPackage = packageName;
        _selectedLabel = label;
        _enabled = true;
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Quick Bubble is ready. Tap the small white edge bubble to open $label.')));
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message ?? 'Could not start Quick Bubble.');
    }
  }

  Future<void> _stop() async {
    try {
      await _channel.invokeMethod<bool>('stop');
      if (mounted) setState(() => _enabled = false);
    } on PlatformException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF11152D),
    appBar: AppBar(
      backgroundColor: Colors.transparent, foregroundColor: _ink, elevation: 0,
      title: const Text('QUICK BUBBLE', style: TextStyle(
        fontSize: 13, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(child: _loading
      ? const Center(child: CircularProgressIndicator(color: Color(0xFFBDA8FF)))
      : ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF454477), Color(0xFF202744)]),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.bubble_chart_rounded, color: Colors.white, size: 30),
              SizedBox(width: 12),
              Expanded(child: Text('Your tiny edge launcher', style: TextStyle(
                color: _ink, fontSize: 18, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 10),
            const Text(
              'A small, low-opacity white bubble stays at the screen edge above other apps. Tap it to open your chosen favourite app. You can drag it to another edge position.',
              style: TextStyle(color: _muted, fontSize: 12, height: 1.55)),
            const SizedBox(height: 15),
            Row(children: [
              Expanded(child: Text(
                !_permission ? 'Overlay permission needed' :
                (_enabled ? 'Active · ${_selectedLabel ?? 'Favourite app'}' : 'Currently off'),
                style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700))),
              if (_enabled) TextButton(onPressed: _stop, child: const Text('Turn off')),
            ]),
            if (!_permission)
              Align(alignment: Alignment.centerLeft, child: FilledButton.icon(
                onPressed: _requestPermission,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Allow display over other apps'),
              )),
          ]),
        ),
        const SizedBox(height: 22),
        const Text('CHOOSE YOUR FAVOURITE APP', style: TextStyle(
          color: _muted, letterSpacing: 1.3, fontSize: 10, fontWeight: FontWeight.w800)),
        const SizedBox(height: 9),
        if (_apps.isEmpty)
          const Text('No launchable apps were found.', style: TextStyle(color: _muted))
        else
          ..._apps.map((app) {
            final selected = app['packageName'] == _selectedPackage;
            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF4C477D) : Colors.white.withOpacity(.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: selected ? const Color(0xFFBDA8FF) : Colors.white12),
              ),
              child: ListTile(
                onTap: () => _chooseApp(app['packageName']!, app['label']!),
                leading: Icon(selected ? Icons.radio_button_checked : Icons.apps_rounded,
                  color: selected ? const Color(0xFFD8C7FF) : _muted),
                title: Text(app['label']!, style: const TextStyle(
                  color: _ink, fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text(app['packageName']!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 9)),
                trailing: selected ? const Icon(Icons.check_circle, color: Color(0xFFBDA8FF)) : null,
              ),
            );
          }),
        if (_error != null) Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB7B7), fontSize: 11))),
        const SizedBox(height: 14),
        const Text(
          'Privacy: The bubble uses Android’s “Display over other apps” permission only to show the launcher. It does not read screen contents, monitor touches outside the bubble, or use an Accessibility Service. You choose the app and can turn the bubble off here.',
          style: TextStyle(color: _muted, fontSize: 10, height: 1.5)),
      ]),
    ),
  );
}
