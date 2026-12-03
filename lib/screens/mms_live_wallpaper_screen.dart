import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MmsLiveWallpaperScreen extends StatefulWidget {
  const MmsLiveWallpaperScreen({super.key});

  @override
  State<MmsLiveWallpaperScreen> createState() => _MmsLiveWallpaperScreenState();
}

class _MmsLiveWallpaperScreenState extends State<MmsLiveWallpaperScreen> {
  static const _channel = MethodChannel('com.mms/wallpaper');
  bool _opening = false;
  String _scene = 'cosmic';

  @override
  void initState() {
    super.initState();
    _loadSavedScene();
  }

  Future<void> _loadSavedScene() async {
    try {
      final saved = await _channel.invokeMethod<String>('getScene');
      if (mounted && saved != null && _scenes.containsKey(saved)) {
        setState(() => _scene = saved);
      }
    } on PlatformException {
      // Keep the default Cosmic preview if native preferences are unavailable.
    }
  }
  static const _scenes = <String, String>{
    'cosmic': 'Cosmic', 'aurora': 'Aurora', 'sunset': 'Sunset',
    'ocean': 'Ocean', 'ember': 'Ember', 'mono': 'Monochrome',
  };
  List<Color> get _sceneColors => switch (_scene) {
    'aurora' => const [Color(0xFF96FFDC), Color(0xFF126E7D), Color(0xFF020C20)],
    'sunset' => const [Color(0xFFFFBE78), Color(0xFFA0375F), Color(0xFF190C2D)],
    'ocean' => const [Color(0xFF50DCFF), Color(0xFF084B87), Color(0xFF01081C)],
    'ember' => const [Color(0xFFFFB95A), Color(0xFF9B2D18), Color(0xFF14050C)],
    'mono' => const [Color(0xFFEBF0FF), Color(0xFF4B556E), Color(0xFF050710)],
    _ => const [Color(0xFF7D69FF), Color(0xFF231C5B), Color(0xFF030516)],
  };

  Future<void> _selectScene(String scene) async {
    try {
      await _channel.invokeMethod<bool>('setScene', {'scene': scene});
      if (mounted) setState(() => _scene = scene);
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.message ?? 'Could not change wallpaper scene.')));
    }
  }

  Future<void> _previewAndApply() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await _channel.invokeMethod<bool>('openSystemPreview');
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.message ?? 'Could not open Android wallpaper preview.')));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF070B22),
    appBar: AppBar(
      title: const Text('MMS LIVE WALLPAPER'),
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          height: 360,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: RadialGradient(
              center: const Alignment(-.45, -.5),
              radius: 1.2,
              colors: _sceneColors,
            ),
            border: Border.all(color: Colors.white24),
          ),
          child: Stack(children: [
            const Positioned(left: 30, top: 44, child: Icon(Icons.auto_awesome, color: Colors.white70, size: 18)),
            const Positioned(right: 55, top: 78, child: Icon(Icons.star, color: Color(0xFFFFE6A6), size: 13)),
            const Positioned(left: 85, bottom: 82, child: Icon(Icons.star, color: Colors.white54, size: 11)),
            Align(alignment: const Alignment(.45, -.12), child: Container(
              width: 178, height: 178,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: Alignment(-.35, -.4),
                  colors: [Color(0xFFD5FFB6), Color(0xFF48B987), Color(0xFF073D55)],
                ),
                boxShadow: [BoxShadow(color: Color(0x8858E8C1), blurRadius: 34, spreadRadius: 8)],
              ),
            )),
            const Positioned(left: 22, bottom: 24, child: Text(
              'MMS  ·  COSMIC LIVE WALLPAPER',
              style: TextStyle(color: Colors.white70, letterSpacing: 1.5, fontSize: 10, fontWeight: FontWeight.w800))),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('Your screen, your universe.',
          style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text(
          'Choose one of six animated native scenes. The wallpaper runs offline and uses procedural artwork rather than unlicensed GIF packs.',
          style: TextStyle(color: Color(0xFFDCE0FF), height: 1.5, fontSize: 13)),
        const SizedBox(height: 18),
        const Text('CHOOSE YOUR SCENE',
          style: TextStyle(color: Color(0xFF9FEAFF), fontSize: 11,
            letterSpacing: 1.6, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: _scenes.entries.map((entry) =>
          ChoiceChip(
            label: Text(entry.value),
            selected: _scene == entry.key,
            onSelected: (_) => _selectScene(entry.key),
            selectedColor: const Color(0xFF245B79),
            backgroundColor: const Color(0xFF151D3A),
            labelStyle: TextStyle(color: _scene == entry.key ? Colors.white : const Color(0xFFDCE0FF)),
          )).toList()),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: _opening ? null : _previewAndApply,
          icon: _opening ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.wallpaper_rounded),
          label: const Text('Preview & set live wallpaper'),
        ),
      ],
    ),
  );
}
