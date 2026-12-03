import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mms/widgets/video_live_background.dart';
import 'package:mms/background/scenic_scene_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders offline painter when no GIF catalogue or weather source is supplied',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: VideoLiveBackground()),
      ),
    );

    expect(find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter.runtimeType.toString() == '_DaypartPainter'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('calls only the explicitly supplied weather loader',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoLiveBackground(
            weatherLoader: () async {
              calls++;
              return const ScenicWeatherSnapshot(
                condition: 'thunderstorm',
                temperatureC: 26,
                isThunderstorm: true,
              );
            },
          ),
        ),
      ),
    );

    await tester.pump();
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });


  testWidgets('pauses refresh timers in background and refreshes on resume',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoLiveBackground(
            weatherLoader: () async {
              calls++;
              return const ScenicWeatherSnapshot(
                condition: 'clear',
                temperatureC: 22,
              );
            },
          ),
        ),
      ),
    );

    await tester.pump();
    expect(calls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(hours: 3));
    expect(calls, 1, reason: 'weather polling must stop while backgrounded');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(calls, 2, reason: 'resume should trigger one fresh weather read');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 2, reason: 'duplicate resume events must not duplicate refreshes');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('keeps the fallback background if weather loading fails',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoLiveBackground(
            weatherLoader: () async => throw StateError('offline'),
          ),
        ),
      ),
    );

    await tester.pump();
    expect(find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter.runtimeType.toString() == '_DaypartPainter'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('retries with the replacement loader after an older request finishes',
      (tester) async {
    final firstRequest = Completer<ScenicWeatherSnapshot?>();
    var replacementCalls = 0;
    final oldLoader = () => firstRequest.future;
    final newLoader = () async {
      replacementCalls++;
      return const ScenicWeatherSnapshot(condition: 'rain');
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VideoLiveBackground(weatherLoader: oldLoader)),
      ),
    );
    await tester.pump();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VideoLiveBackground(weatherLoader: newLoader)),
      ),
    );
    firstRequest.complete(
      const ScenicWeatherSnapshot(condition: 'clear'),
    );
    await tester.pump();
    await tester.pump();

    expect(replacementCalls, 1,
        reason: 'a loader replacement must not be lost behind an in-flight request');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('queues a fresh weather read when the app resumes during a request',
      (tester) async {
    final firstRequest = Completer<ScenicWeatherSnapshot?>();
    var calls = 0;
    final loader = () {
      calls++;
      if (calls == 1) return firstRequest.future;
      return Future.value(const ScenicWeatherSnapshot(condition: 'cloudy'));
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VideoLiveBackground(weatherLoader: loader)),
      ),
    );
    await tester.pump();
    expect(calls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    firstRequest.complete(const ScenicWeatherSnapshot(condition: 'clear'));
    await tester.pump();
    await tester.pump();

    expect(calls, 2,
        reason: 'resume refresh must run after the older request releases the lock');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ignores a weather response that finishes while backgrounded', (tester) async {
    final request = Completer<ScenicWeatherSnapshot?>();
    var calls = 0;
    final loader = () {
      calls++;
      if (calls == 1) return request.future;
      return Future.value(const ScenicWeatherSnapshot(condition: 'rain'));
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VideoLiveBackground(weatherLoader: loader)),
      ),
    );
    await tester.pump();
    expect(calls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    request.complete(const ScenicWeatherSnapshot(condition: 'thunderstorm'));
    await tester.pump();
    await tester.pump();
    expect(calls, 1,
        reason: 'background completion must not start another network read');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(calls, 2,
        reason: 'resume performs one fresh read after discarding the stale response');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('does not schedule work after disposal while a request is pending',
      (tester) async {
    final request = Completer<ScenicWeatherSnapshot?>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoLiveBackground(weatherLoader: () {
            calls++;
            return request.future;
          }),
        ),
      ),
    );
    await tester.pump();
    expect(calls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    request.complete(const ScenicWeatherSnapshot(condition: 'clear'));
    await tester.pump();
    await tester.pump();
    expect(calls, 1);
  });

  testWidgets('clears queued refresh when the weather loader is removed',
      (tester) async {
    final pending = Completer<ScenicWeatherSnapshot?>();
    var replacementCalls = 0;
    final oldLoader = () => pending.future;
    final replacementLoader = () async {
      replacementCalls++;
      return const ScenicWeatherSnapshot(condition: 'cloudy');
    };

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: VideoLiveBackground(weatherLoader: oldLoader)),
    ));
    await tester.pump();

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: VideoLiveBackground()),
    ));
    pending.complete(const ScenicWeatherSnapshot(condition: 'clear'));
    await tester.pump();
    await tester.pump();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: VideoLiveBackground(weatherLoader: replacementLoader)),
    ));
    await tester.pump();
    await tester.pump();

    expect(replacementCalls, 1,
        reason: 'removing a loader must not leave a stale queued refresh behind');
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
