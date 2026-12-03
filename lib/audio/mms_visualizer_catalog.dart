import 'package:flutter/foundation.dart';

/// Fifteen distinct MMS visualizer scene definitions.
final ValueNotifier<int> mmsSelectedVisualizerWorld = ValueNotifier<int>(0);
/// Each rendererIndex maps to its own branch in shaders/mms_visualizer.frag.
class MmsVisualizerScene {
  const MmsVisualizerScene({
    required this.index,
    required this.rendererIndex,
    required this.engine,
    required this.name,
    required this.preset,
    required this.referenceFamily,
    required this.audioMapping,
  });

  final int index;
  final int rendererIndex;
  final String engine;
  final String name;
  final String preset;
  final bool referenceFamily;
  final String audioMapping;
}

const mmsVisualizerEngines = <String>[
  'Mesh Grid',
  'Equalizer Rings',
  'Waveform Ribbons',
  'Textured Sphere',
  'Particle Field',
  'MMS Cosmic Spiral',
  'MMS Ocean Caustics',
  'MMS Organic Garden',
  'MMS Prismatic City',
  'MMS Aurora Reactor',
  'MMS Quantum Bloom',
  'MMS Tidal Nebula',
  'MMS Rhythm Party',
  'MMS Spectral Lightfall',
  'MMS Audio Tunnel',
];

const mmsVisualizerScenes = <MmsVisualizerScene>[
  MmsVisualizerScene(index: 0, rendererIndex: 0, engine: 'Mesh Grid', name: 'Desert Terrain', preset: 'Signature', referenceFamily: true, audioMapping: 'Bass displaces the terrain; mids bend the grid; treble illuminates the ridge edges.'),
  MmsVisualizerScene(index: 1, rendererIndex: 1, engine: 'Equalizer Rings', name: 'Radial Spectrum', preset: 'Signature', referenceFamily: true, audioMapping: 'Seventy-two radial spectrum bars and concentric rings pulse from separate frequency bands.'),
  MmsVisualizerScene(index: 2, rendererIndex: 2, engine: 'Waveform Ribbons', name: 'Tri-band Ribbons', preset: 'Signature', referenceFamily: true, audioMapping: 'Three independent flowing ribbons ripple with different frequency-driven phases and amplitudes.'),
  MmsVisualizerScene(index: 3, rendererIndex: 3, engine: 'Textured Sphere', name: 'Resonance Orb', preset: 'Signature', referenceFamily: true, audioMapping: 'A faceted spherical shell deforms with bass and gains high-frequency edge refraction.'),
  MmsVisualizerScene(index: 4, rendererIndex: 4, engine: 'Particle Field', name: 'Particle Burst', preset: 'Signature', referenceFamily: true, audioMapping: 'A 96-particle field drifts, scatters and brightens with the live spectrum.'),
  MmsVisualizerScene(index: 5, rendererIndex: 5, engine: 'MMS Cosmic Spiral', name: 'Galaxy Arms', preset: 'Signature', referenceFamily: false, audioMapping: 'A logarithmic multi-arm galaxy rotates and changes arm thickness with bass energy.'),
  MmsVisualizerScene(index: 6, rendererIndex: 6, engine: 'MMS Ocean Caustics', name: 'Ocean Caustics', preset: 'Signature', referenceFamily: false, audioMapping: 'Layered directional water sheets undulate while caustic highlights react to treble.'),
  MmsVisualizerScene(index: 7, rendererIndex: 7, engine: 'MMS Organic Garden', name: 'Living Canopy', preset: 'Signature', referenceFamily: false, audioMapping: 'Branching stems sway while leaf geometry and drifting pollen respond to separate bands.'),
  MmsVisualizerScene(index: 8, rendererIndex: 8, engine: 'MMS Prismatic City', name: 'Prismatic Skyline', preset: 'Signature', referenceFamily: false, audioMapping: 'A geometric skyline shifts in parallax; building heights and luminous edges follow the beat.'),
  MmsVisualizerScene(index: 9, rendererIndex: 9, engine: 'MMS Aurora Reactor', name: 'Aurora Curtains', preset: 'Signature', referenceFamily: false, audioMapping: 'Five magnetic light curtains braid vertically at independent speeds and react to bass and treble.'),
  MmsVisualizerScene(index: 10, rendererIndex: 10, engine: 'MMS Quantum Bloom', name: 'Quantum Bloom', preset: 'Signature', referenceFamily: false, audioMapping: 'A radial interference flower opens and contracts with bass while its lattice rotates with mids.'),
  MmsVisualizerScene(index: 11, rendererIndex: 11, engine: 'MMS Tidal Nebula', name: 'Tidal Nebula', preset: 'Signature', referenceFamily: false, audioMapping: 'A fluid, noise-driven nebula vortex curls around a moving core with spectrum-lit particles.'),
  MmsVisualizerScene(index: 12, rendererIndex: 12, engine: 'MMS Rhythm Party', name: 'Rhythm Party', preset: 'Signature', referenceFamily: false, audioMapping: 'Five animated silhouettes bounce and dance on a miniature planetary stage to the beat.'),
  MmsVisualizerScene(index: 13, rendererIndex: 13, engine: 'MMS Spectral Lightfall', name: 'Spectral Lightfall', preset: 'Signature', referenceFamily: false, audioMapping: 'Twelve falling light shafts move at different rates; bass stretches beams and treble adds sparks.'),
  MmsVisualizerScene(index: 14, rendererIndex: 14, engine: 'MMS Audio Tunnel', name: 'Warp Tunnel', preset: 'Signature', referenceFamily: false, audioMapping: 'Perspective tunnel rings rush toward the viewer with bass while mids twist and treble streaks.'),
];
