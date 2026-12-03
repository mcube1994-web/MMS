import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'scenic_scene_selector.dart';

/// Persists the daily GIF catalogue choice so app restarts do not reshuffle it.
class ScenicDailySelection {
  const ScenicDailySelection({
    required this.index,
    required this.localDate,
  });

  final int index;
  final DateTime localDate;
}

class ScenicSceneStore {
  ScenicSceneStore(this._preferences);

  static const _recordKey = 'cube.scenic.daily.record.v2';
  // Older releases stored the index and date independently.
  static const _indexKey = 'cube.scenic.daily.index.v1';
  static const _dateKey = 'cube.scenic.daily.date.v1';

  final SharedPreferences _preferences;
  final ScenicDailyRotation _rotation = const ScenicDailyRotation();

  ScenicDailySelection? readSelection() {
    final raw = _preferences.getString(_recordKey);
    if (raw != null) {
      try {
        final record = jsonDecode(raw) as Map<String, dynamic>;
        final index = record['index'];
        final date = DateTime.tryParse(record['date'] as String? ?? '');
        if (index is int && index >= 0 && date != null) {
          return ScenicDailySelection(
            index: index,
            localDate: DateTime(date.year, date.month, date.day),
          );
        }
      } catch (_) {
        // A damaged atomic record can fall back to the previous format.
      }
    }

    final legacyIndex = _preferences.getInt(_indexKey);
    final legacyDate = DateTime.tryParse(
      _preferences.getString(_dateKey) ?? '',
    );
    if (legacyIndex == null || legacyIndex < 0 || legacyDate == null) {
      return null;
    }
    return ScenicDailySelection(
      index: legacyIndex,
      localDate: DateTime(legacyDate.year, legacyDate.month, legacyDate.day),
    );
  }

  Future<ScenicDailySelection> selectForToday({
    required DateTime localDate,
    required int sceneCount,
  }) async {
    if (sceneCount < 1) {
      throw ArgumentError.value(sceneCount, 'sceneCount', 'Must be positive');
    }
    final previous = readSelection();
    final index = _rotation.indexFor(
      localDate: localDate,
      sceneCount: sceneCount,
      previousIndex: previous?.index,
      previousSelectionDate: previous?.localDate,
    );
    final date = DateTime(localDate.year, localDate.month, localDate.day);
    final dateText = '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final saved = await _preferences.setString(_recordKey, jsonEncode({
      'index': index,
      'date': dateText,
    }));
    if (!saved) {
      throw StateError('Could not persist the daily scenic selection');
    }
    await _preferences.remove(_indexKey);
    await _preferences.remove(_dateKey);
    return ScenicDailySelection(index: index, localDate: date);
  }
}
