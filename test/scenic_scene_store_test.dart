import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_cube/background/scenic_scene_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ScenicSceneStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists a daily choice across store instances', () async {
      final preferences = await SharedPreferences.getInstance();
      final first = await ScenicSceneStore(preferences).selectForToday(
        localDate: DateTime(2026, 11, 30, 9),
        sceneCount: 6,
      );
      final restored = ScenicSceneStore(preferences).readSelection();
      expect(restored, isNotNull);
      expect(restored!.index, first.index);
      expect(restored.localDate, DateTime(2026, 11, 30));
      expect(preferences.getString('cube.scenic.daily.record.v2'), isNotNull);
    });

    test('keeps today stable and avoids yesterday on next day', () async {
      final preferences = await SharedPreferences.getInstance();
      final store = ScenicSceneStore(preferences);
      final first = await store.selectForToday(
        localDate: DateTime(2026, 11, 30),
        sceneCount: 6,
      );
      final sameDay = await store.selectForToday(
        localDate: DateTime(2026, 11, 30, 22),
        sceneCount: 6,
      );
      final nextDay = await store.selectForToday(
        localDate: DateTime(2026, 12, 1),
        sceneCount: 6,
      );
      expect(sameDay.index, first.index);
      expect(nextDay.index, isNot(first.index));
    });

    test('returns no selection for missing or malformed saved date', () async {
      SharedPreferences.setMockInitialValues({
        'cube.scenic.daily.record.v2': '{"index":2,"date":"bad-date"}',
        'cube.scenic.daily.index.v1': 2,
        'cube.scenic.daily.date.v1': 'not-a-date',
      });
      final preferences = await SharedPreferences.getInstance();
      expect(ScenicSceneStore(preferences).readSelection(), isNull);
    });

    test('reads and migrates the previous two-key selection on next save', () async {
      SharedPreferences.setMockInitialValues({
        'cube.scenic.daily.index.v1': 3,
        'cube.scenic.daily.date.v1': '2026-11-29',
      });
      final preferences = await SharedPreferences.getInstance();
      final store = ScenicSceneStore(preferences);
      expect(store.readSelection()?.index, 3);
      final migrated = await store.selectForToday(
        localDate: DateTime(2026, 11, 29),
        sceneCount: 6,
      );
      expect(migrated.index, 3);
      expect(preferences.getString('cube.scenic.daily.record.v2'), isNotNull);
      expect(preferences.getInt('cube.scenic.daily.index.v1'), isNull);
      expect(preferences.getString('cube.scenic.daily.date.v1'), isNull);
    });

    test('rejects an empty catalogue instead of persisting an invalid index', () async {
      final preferences = await SharedPreferences.getInstance();
      expect(
        ScenicSceneStore(preferences).selectForToday(
          localDate: DateTime(2026, 11, 30),
          sceneCount: 0,
        ),
        throwsArgumentError,
      );
      expect(preferences.getString('cube.scenic.daily.record.v2'), isNull);
    });
  });
}
