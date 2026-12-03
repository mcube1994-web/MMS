import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'background/mms_global_wallpaper.dart';
import 'screens/permission_setup_screen.dart';
import 'theme/mms_theme.dart';
import 'screens/home_screen.dart' show HomeScreen, mmsHomeScreenKey, HomeScreenState;
import 'screens/online_music_screen.dart';
import 'screens/now_playing_screen.dart';
import 'screens/mms_video_library_screen.dart';
import 'screens/anime_browser_screen.dart';
import 'screens/equalizer_screen.dart';
import 'screens/sound_environment_screen.dart';
import 'screens/visualizer_prototype_screen.dart';
import 'screens/mms_ebook_library_screen.dart';
import 'screens/voice_assistant_screen.dart';
import 'widgets/mms_internal_navigation_bubble.dart';

final GlobalKey<NavigatorState> mmsNavigatorKey = GlobalKey<NavigatorState>();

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

  void _openBubbleDestination(String destination) {
    final navigator = mmsNavigatorKey.currentState;
    if (navigator == null) return;

    void open(Widget page) {
      navigator.push(MaterialPageRoute<void>(builder: (_) => page));
    }

    switch (destination) {
      case 'home':
        navigator.popUntil((route) => route.isFirst);
        mmsHomeScreenKey.currentState?.openHomeTab(0);
        break;
      case 'online':
        open(const MmsOnlineMusicScreen());
        break;
      case 'offline':
        navigator.popUntil((route) => route.isFirst);
        mmsHomeScreenKey.currentState?.openLibrary(1);
        break;
      case 'videos':
        open(const MmsVideoLibraryScreen());
        break;
      case 'movies':
        open(const AnimeBrowserScreen(initialSite: 'All Site Hub'));
        break;
      case 'books':
        open(const MmsEbookLibraryScreen());
        break;
      case 'player':
        open(const NowPlayingScreen());
        break;
      case 'equalizer':
        open(const MmsEqualizerScreen());
        break;
      case 'visualizer':
        open(const VisualizerPrototypeScreen());
        break;
      case 'sound':
        open(const MmsSoundEnvironmentScreen());
        break;
      case 'voice':
        open(const MmsVoiceAssistantScreen());
        break;
      default:
        break;
    }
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
        // Keep the scenic wallpaper visible while restoring readable contrast
        // across transparent Home and Online Music routes.
        const IgnorePointer(
          child: ColoredBox(color: Color(0x66040A18)),
        ),
        if (child != null) child,
        if (!_loading && _setupComplete)
          MmsInternalNavigationBubble(onSelect: _openBubbleDestination),
      ],
    ),
    home: _loading
      ? const Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator(color: Color(0xFF9FEAFF))),
        )
      : (_setupComplete
          ? HomeScreen(key: mmsHomeScreenKey)
          : MmsPermissionSetupScreen(onComplete: _completeSetup)),
  );
}
