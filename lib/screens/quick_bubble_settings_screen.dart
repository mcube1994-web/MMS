import 'package:flutter/material.dart';

/// Explains the MMS-only navigation bubble. No Android overlay permission,
/// installed-app enumeration, accessibility access or notification permission
/// is used by this in-app control.
class QuickBubbleSettingsScreen extends StatelessWidget {
  const QuickBubbleSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('MMS NAVIGATION BUBBLE'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.09),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.apps_rounded,
                          color: Color(0xFF282744), size: 30),
                    ),
                  ),
                  SizedBox(height: 18),
                  Text(
                    'One bubble for all MMS screens',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'The small white bubble stays above MMS pages while you listen to music. Tap it to switch to Offline Song, My Videos, Movies, Now Playing, Equalizer, Visualizer, eBook and other MMS sections.',
                    style: TextStyle(
                      color: Color(0xFFD7D7F2),
                      fontSize: 13,
                      height: 1.55,
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'MMS internal navigation only. It does not open other installed apps and does not need Display over other apps, Accessibility or notification permissions.',
                    style: TextStyle(
                      color: Color(0xFF9FEAFF),
                      fontSize: 12,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
