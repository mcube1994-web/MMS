import 'package:flutter/material.dart';
import 'features/offline_music/offline_music_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MmsApp());
}

class MmsApp extends StatelessWidget {
  const MmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF07172B);
    return MaterialApp(
      title: 'MMS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B70FF),
          brightness: Brightness.dark,
        ),
      ),
      home: const OfflineMusicPage(),
    );
  }
}
