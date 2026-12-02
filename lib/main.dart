import 'package:flutter/material.dart';
import 'features/home/explore_page.dart';
import 'features/weather/live_weather_backdrop.dart';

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
          scaffoldBackgroundColor: Colors.transparent,
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF8AB8E8),
            brightness: Brightness.dark,
          ),
        ),
        builder: (context, child) => LiveWeatherBackdrop(
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ExplorePage(),
      );
}
