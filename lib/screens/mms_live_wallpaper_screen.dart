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
            gradient: const RadialGradient(
              center: Alignment(-.45, -.5),
              radius: 1.2,
              colors: [Color(0xFF4D3A9A), Color(0xFF122C55), Color(0xFF05091D)],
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
          'V1 uses a native animated starfield with orbiting planets. It runs as an Android live wallpaper and works offline. Licensed GIF packs and the six weather/time scene collection are still being added.',
          style: TextStyle(color: Color(0xFFDCE0FF), height: 1.5, fontSize: 13)),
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
