import 'dart:ui' show Size;
import 'package:flutter/widgets.dart' show EditableText, Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:mms/app.dart';

void main() {
  testWidgets('Home follows the approved reference layout', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MmsApp());
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Good Morning'), findsOneWidget);
    expect(find.text('Dreamy\nEscape'), findsOneWidget);
    expect(find.text('Your destinations'), findsOneWidget);
    expect(find.text('Online Song'), findsOneWidget);
    expect(find.text('Offline Song'), findsOneWidget);
    expect(find.text('eBook'), findsOneWidget);
    expect(find.text('Not included in this build'), findsOneWidget);
    expect(find.text('Movie'), findsOneWidget);
    expect(find.text('Recently Played'), findsOneWidget);
    expect(find.text('PREMIUM'), findsNothing);
  });

  testWidgets('Library tabs and playlist creation are interactive',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MmsApp());
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Library').last);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('My Library'), findsOneWidget);
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('Songs'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Artists'), findsOneWidget);

    await tester.tap(find.text('Playlists').last);
    await tester.pump();
    expect(find.text('Create New Playlist'), findsOneWidget);
    await tester.tap(find.text('Create New Playlist'));
    await tester.pump();
    expect(find.text('Playlist name'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('playlist-name-input')), 'Road Trip');
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.text('Road Trip'), findsOneWidget);

    await tester.tap(find.text('Songs').last);
    await tester.pump();
    expect(find.text('No songs scanned yet'), findsOneWidget);
  });
}
