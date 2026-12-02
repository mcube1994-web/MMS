import 'package:flutter/material.dart';
import 'features/home/explore_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MmsApp());
}

class MmsApp extends StatelessWidget {
  const MmsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MMS',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF080F1D),
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF8AB8E8),
        brightness: Brightness.dark,
      ),
    ),
    home: const ExplorePage(),
  );
}
