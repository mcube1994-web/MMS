import 'package:flutter_test/flutter_test.dart';
import 'package:mms/audio/mms_visualizer_catalog.dart';

void main() {
  group('MMS visualizer engine catalogue', () {
    test('contains 15 engines and 30 unique scene presets', () {
      expect(mmsVisualizerEngines, hasLength(15));
      expect(mmsVisualizerScenes, hasLength(30));
      expect(mmsVisualizerScenes.map((scene) => scene.index).toSet(), hasLength(30));
      expect(mmsVisualizerScenes.map((scene) => scene.rendererIndex).toSet(), hasLength(30));
      expect(mmsVisualizerScenes.map((scene) => scene.rendererIndex).toSet(), containsAll(List<int>.generate(30, (i) => i)));
      expect(mmsVisualizerScenes.map((scene) => scene.name).toSet(), hasLength(30));
    });

    test('contains eleven reference engines and four original MMS engines', () {
      final reference = mmsVisualizerScenes.where((scene) => scene.referenceFamily).toList();
      final original = mmsVisualizerScenes.where((scene) => !scene.referenceFamily).toList();
      expect(reference.map((scene) => scene.engine).toSet(), hasLength(11));
      expect(original.map((scene) => scene.engine).toSet(), hasLength(4));
    });

    test('every engine has exactly two distinct presets', () {
      for (final engine in mmsVisualizerEngines) {
        final scenes = mmsVisualizerScenes.where((scene) => scene.engine == engine).toList();
        expect(scenes, hasLength(2), reason: engine);
        expect(scenes.map((scene) => scene.preset).toSet(), hasLength(2), reason: engine);
        expect(scenes[0].index, isNot(scenes[1].index), reason: engine);
      }
    });

    test('every scene documents independent bass, mid and treble behavior', () {
      for (final scene in mmsVisualizerScenes) {
        expect(scene.audioMapping, contains('Bass'));
        expect(scene.audioMapping, contains('mids'));
        expect(scene.audioMapping, contains('treble'));
      }
    });
  });
}
