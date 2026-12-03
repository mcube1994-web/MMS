import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'background/mms_global_wallpaper.dart';
import 'screens/home_screen.dart';
import 'screens/permission_setup_screen.dart';
import 'theme/mms_theme.dart';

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
