import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/cube_theme.dart';

class MmsApp extends StatelessWidget {
  const TheCubeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MMS',
      debugShowCheckedModeBanner: false,
      theme: CubeTheme.dark(),
      home: const HomeScreen(),
    );
  }
}
