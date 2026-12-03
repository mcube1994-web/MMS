/// Fifteen distinct MMS visualizer scene definitions.
/// Renderers are original MMS implementations; names describe the visual language,
/// not copied third-party preset names.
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
  MmsVisualizerScene(index: 0, rendererIndex: 0, engine: 'Mesh Grid', name: 'Desert Terrain', preset: 'Signature', referenceFamily: true, audioMapping: 'Bass-driven terrain displacement; mids bend the grid; treble lights ridge edges.'),
  MmsVisualizerScene(index: 1, rendererIndex: 1, engine: 'Equalizer Rings', name: 'Radial Spectrum', preset: 'Signature', referenceFamily: true, audioMapping: 'Concentric frequency arcs expand independently and rotate by band energy.'),
  MmsVisualizerScene(index: 2, rendererIndex: 2, engine: 'Waveform Ribbons', name: 'Tri-band Ribbons', preset: 'Signature', referenceFamily: true, audioMapping: 'Three band-separated ribbons ripple with different phase and amplitude.'),
  MmsVisualizerScene(index: 3, rendererIndex: 3, engine: 'Textured Sphere', name: 'Resonance Orb', preset: 'Signature', referenceFamily: true, audioMapping: 'Faceted orb deformation and refraction track bass, mids and treble separately.'),
  MmsVisualizerScene(index: 4, rendererIndex: 4, engine: 'Particle Field', name: 'Particle Burst', preset: 'Signature', referenceFamily: true, audioMapping: 'Particle trajectories, burst radius and spark density respond to live audio.'),
  MmsVisualizerScene(index: 5, rendererIndex: 5, engine: 'MMS Cosmic Spiral', name: 'Galaxy Arms', preset: 'Signature', referenceFamily: false, audioMapping: 'Logarithmic galaxy arms rotate and thicken to bass energy.'),
  MmsVisualizerScene(index: 6, rendererIndex: 6, engine: 'MMS Ocean Caustics', name: 'Ocean Surface', preset: 'Signature', referenceFamily: false, audioMapping: 'Directional water sheets undulate; moving caustic light reacts to treble.'),
  MmsVisualizerScene(index: 7, rendererIndex: 7, engine: 'MMS Organic Garden', name: 'Living Canopy', preset: 'Signature', referenceFamily: false, audioMapping: 'Branching stems grow and sway; leaf geometry and pollen respond independently.'),
  MmsVisualizerScene(index: 8, rendererIndex: 8, engine: 'MMS Prismatic City', name: 'Neon Skyline', preset: 'Signature', referenceFamily: false, audioMapping: 'Crystal towers parallax, tilt, and reveal audio-driven edge glints.'),
  MmsVisualizerScene(index: 9, rendererIndex: 9, engine: 'MMS Aurora Reactor', name: 'Polar Lights', preset: 'Signature', referenceFamily: false, audioMapping: 'Layered magnetic curtains braid vertically with independent wave speeds.'),
  MmsVisualizerScene(index: 10, rendererIndex: 10, engine: 'MMS Quantum Bloom', name: 'Lotus Probability', preset: 'Signature', referenceFamily: false, audioMapping: 'Radial petals open/close; interference lattices rotate with mids.'),
  MmsVisualizerScene(index: 11, rendererIndex: 11, engine: 'MMS Tidal Nebula', name: 'Fluid Vortex', preset: 'Signature', referenceFamily: false, audioMapping: 'Fluid vortex advects coloured clouds around a moving core.'),
  MmsVisualizerScene(index: 12, rendererIndex: 12, engine: 'MMS Rhythm Party', name: 'MORNING WOOD', preset: 'Signature', referenceFamily: false, audioMapping: 'Ten to twelve upright characters dance to the beat, collide, stumble, see spinning stars, recover and rejoin the dance.'),
  MmsVisualizerScene(index: 13, rendererIndex: 13, engine: 'MMS Spectral Lightfall', name: 'Lightfall Chamber', preset: 'Signature', referenceFamily: false, audioMapping: 'Vertical light shafts fall at individual rates; treble sparks and bass stretches beams.'),
  MmsVisualizerScene(index: 14, rendererIndex: 14, engine: 'MMS Audio Tunnel', name: 'Warp Passage', preset: 'Signature', referenceFamily: false, audioMapping: 'Perspective tunnel rings rush toward viewer with bass; mids twist and treble streaks.'),
];
