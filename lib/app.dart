import 'package:flutter/material.dart';

import 'screens/anime_browser_screen.dart';
import 'screens/equalizer_screen.dart';
import 'screens/mind_space_screen.dart';
import 'screens/online_music_screen.dart';
import 'screens/sound_environment_screen.dart';
import 'screens/voice_assistant_screen.dart';
import 'screens/visualizer_prototype_screen.dart';
import 'widgets/mms_in_app_quick_bubble.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background/mms_global_wallpaper.dart';
import 'screens/home_screen.dart';
import 'screens/permission_setup_screen.dart';
import 'screens/mms_video_library_screen.dart';
import 'screens/mms_ebook_library_screen.dart';
import 'screens/mms_live_wallpaper_screen.dart';
import 'theme/mms_theme.dart';

final GlobalKey<NavigatorState> mmsNavigatorKey = GlobalKey<NavigatorState>();

void _openMmsShortcut(String destination) {
  final navigator = mmsNavigatorKey.currentState;
  if (navigator == null) return;
  final Widget? screen = switch (destination) {
    'voice' => const MmsVoiceAssistantScreen(),
    'music' => const MmsOnlineMusicScreen(),
    'movies' => const MmsVideoLibraryScreen(),
    'ebook' => const MmsEbookLibraryScreen(),
    'wallpaper' => const MmsLiveWallpaperScreen(),
    'videos' => const MmsVideoLibraryScreen(),
    'anime' => const AnimeBrowserScreen(),
    'visualizer' => const VisualizerPrototypeScreen(),
    'equalizer' => const MmsEqualizerScreen(),
    'sound' => const MmsSoundEnvironmentScreen(),
    'mind' => const MindSpaceScreen(),
    'library' => const HomeScreen(initialTab: 2),
    _ => null,
  };
  if (screen != null) {
    navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

class MmsApp extends StatefulWidget {
  const MmsApp({super.key});

  @override
  State<MmsApp> createState() => _MmsAppState();
}

class _MmsAppState extends State<MmsApp> {
  bool _loading = true;
  bool _setupComplete = false;

  @override
  void initState() {
    super.initState();
    _loadSetupState();
  }

  Future<void> _loadSetupState() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _setupComplete = preferences.getBool('mms.permission_setup.complete.v1') ?? false;
      _loading = false;
    });
  }

  Future<void> _completeSetup() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('mms.permission_setup.complete.v1', true);
    if (mounted) setState(() => _setupComplete = true);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MMS',
    debugShowCheckedModeBanner: false,
    navigatorKey: mmsNavigatorKey,
    theme: MmsTheme.dark(),
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        const MmsGlobalWallpaper(),
        if (child != null) child,
        if (_setupComplete) MmsInAppQuickBubble(onOpen: _openMmsShortcut),
      ],
    ),
    home: _loading
      ? const Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator(color: Color(0xFF9FEAFF))),
        )
      : (_setupComplete
          ? const HomeScreen()
          : MmsPermissionSetupScreen(onComplete: _completeSetup)),
  );
}
