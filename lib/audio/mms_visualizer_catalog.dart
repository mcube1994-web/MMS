/// Thirty MMS visualizer looks: 11 Vizz.fm-inspired engine families plus
/// four original MMS families, with two distinct scene presets per family.
/// The renderer indices map one-to-one to the 30 separate shader compositions.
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
  /// The actual branch index in shaders/mms_visualizer.frag.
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
  'Wavy Form',
  'Textured Sphere',
  'Dot Grid',
  'Particle Dance',
  'Audio Tunnel',
  'Frequency Hallway',
  'Polar Curves',
  'Light Fall',
  'Bug Eyed',
  'MMS Cosmic Field',
  'MMS Oceanic Forms',
  'MMS Organic Garden',
  'MMS Prismatic Architecture',
];

const mmsVisualizerScenes = <MmsVisualizerScene>[
  MmsVisualizerScene(index: 0, rendererIndex: 20, engine: 'Mesh Grid', name: 'Ocean World', preset: 'Liquid Horizon', referenceFamily: true, audioMapping: 'Bass → swell · mids → ripple · treble → foam'),
  MmsVisualizerScene(index: 1, rendererIndex: 22, engine: 'Mesh Grid', name: 'Desert Dunes', preset: 'Golden Ridge', referenceFamily: true, audioMapping: 'Bass → ridge height · mids → dune drift · treble → sand glints'),
  MmsVisualizerScene(index: 2, rendererIndex: 1, engine: 'Equalizer Rings', name: 'Cosmic Collision', preset: 'Twin Impact', referenceFamily: true, audioMapping: 'Bass → ring expansion · mids → orbit · treble → sparks'),
  MmsVisualizerScene(index: 3, rendererIndex: 16, engine: 'Equalizer Rings', name: 'Lunar Eclipse', preset: 'Corona Halo', referenceFamily: true, audioMapping: 'Bass → corona size · mids → arc rotation · treble → rim shimmer'),
  MmsVisualizerScene(index: 4, rendererIndex: 8, engine: 'Wavy Form', name: 'Liquid Dreams', preset: 'Silk Current', referenceFamily: true, audioMapping: 'Bass → broad folds · mids → wave bend · treble → fine ripples'),
  MmsVisualizerScene(index: 5, rendererIndex: 19, engine: 'Wavy Form', name: 'Waterfall', preset: 'Falling Light', referenceFamily: true, audioMapping: 'Bass → flow volume · mids → stream sway · treble → droplets'),
  MmsVisualizerScene(index: 6, rendererIndex: 13, engine: 'Textured Sphere', name: 'Crystal Cave', preset: 'Faceted Orb', referenceFamily: true, audioMapping: 'Bass → facet deformation · mids → refraction · treble → crystal glints'),
  MmsVisualizerScene(index: 7, rendererIndex: 29, engine: 'Textured Sphere', name: 'Volcanic Core', preset: 'Molten Texture', referenceFamily: true, audioMapping: 'Bass → molten bulge · mids → heat waves · treble → embers'),
  MmsVisualizerScene(index: 8, rendererIndex: 9, engine: 'Dot Grid', name: 'Nature World', preset: 'Moss Bead Field', referenceFamily: true, audioMapping: 'Bass → terrain lift · mids → canopy sway · treble → firefly dots'),
  MmsVisualizerScene(index: 9, rendererIndex: 7, engine: 'Dot Grid', name: 'NeuroFocus', preset: 'Synapse Lattice', referenceFamily: true, audioMapping: 'Bass → lattice depth · mids → pattern phase · treble → synapse sparks'),
  MmsVisualizerScene(index: 10, rendererIndex: 11, engine: 'Particle Dance', name: 'Nebula Drift', preset: 'Particle Cathedral', referenceFamily: true, audioMapping: 'Bass → particle density · mids → cloud drift · treble → star sparkle'),
  MmsVisualizerScene(index: 11, rendererIndex: 18, engine: 'Particle Dance', name: 'Coral Reef', preset: 'Bioluminescent Swarm', referenceFamily: true, audioMapping: 'Bass → coral pulse · mids → current · treble → organism glow'),
  MmsVisualizerScene(index: 12, rendererIndex: 2, engine: 'Audio Tunnel', name: 'Space Journey', preset: 'Warp Corridor', referenceFamily: true, audioMapping: 'Bass → tunnel depth · mids → twist · treble → star streaks'),
  MmsVisualizerScene(index: 13, rendererIndex: 12, engine: 'Audio Tunnel', name: 'Quantum Tunnel', preset: 'Prism Passage', referenceFamily: true, audioMapping: 'Bass → tunnel pulse · mids → spiral geometry · treble → edge glints'),
  MmsVisualizerScene(index: 14, rendererIndex: 27, engine: 'Frequency Hallway', name: 'Holographic City', preset: 'Neon Frequency Hall', referenceFamily: true, audioMapping: 'Bass → building scale · mids → corridor parallax · treble → window lights'),
  MmsVisualizerScene(index: 15, rendererIndex: 28, engine: 'Frequency Hallway', name: 'Cyberpunk Streets', preset: 'Rainlight Avenue', referenceFamily: true, audioMapping: 'Bass → road pulse · mids → sign motion · treble → rain streaks'),
  MmsVisualizerScene(index: 16, rendererIndex: 24, engine: 'Polar Curves', name: 'Sacred Geometry', preset: 'Polar Observatory', referenceFamily: true, audioMapping: 'Bass → petal radius · mids → curve rotation · treble → fine traces'),
  MmsVisualizerScene(index: 17, rendererIndex: 25, engine: 'Polar Curves', name: 'Mandala', preset: 'Lotus Curves', referenceFamily: true, audioMapping: 'Bass → petal bloom · mids → symmetry phase · treble → ring detail'),
  MmsVisualizerScene(index: 18, rendererIndex: 15, engine: 'Light Fall', name: 'Solar Flare', preset: 'Solar Cascade', referenceFamily: true, audioMapping: 'Bass → flare expansion · mids → arc flow · treble → sparks'),
  MmsVisualizerScene(index: 19, rendererIndex: 10, engine: 'Light Fall', name: 'Aurora Borealis', preset: 'Northern Lightfall', referenceFamily: true, audioMapping: 'Bass → curtain lift · mids → ribbon sway · treble → shimmer'),
  MmsVisualizerScene(index: 20, rendererIndex: 26, engine: 'Bug Eyed', name: 'Prism Portal', preset: 'Refractive Eye', referenceFamily: true, audioMapping: 'Bass → lens radius · mids → facet rotation · treble → spectral edges'),
  MmsVisualizerScene(index: 21, rendererIndex: 4, engine: 'Bug Eyed', name: 'Fractal Bloom', preset: 'Compound Bloom', referenceFamily: true, audioMapping: 'Bass → bloom size · mids → branching · treble → micro petals'),
  MmsVisualizerScene(index: 22, rendererIndex: 0, engine: 'MMS Cosmic Field', name: 'Galaxy Universe', preset: 'Deep Spiral', referenceFamily: false, audioMapping: 'Bass → arm density · mids → orbital drift · treble → stars'),
  MmsVisualizerScene(index: 23, rendererIndex: 5, engine: 'MMS Cosmic Field', name: 'Swargaloka', preset: 'Celestial Temple', referenceFamily: false, audioMapping: 'Bass → radial rays · mids → veil motion · treble → sacred glints'),
  MmsVisualizerScene(index: 24, rendererIndex: 3, engine: 'MMS Oceanic Forms', name: 'Deep Sea', preset: 'Abyssal Current', referenceFamily: false, audioMapping: 'Bass → deep swell · mids → current flow · treble → bioluminescence'),
  MmsVisualizerScene(index: 25, rendererIndex: 17, engine: 'MMS Oceanic Forms', name: 'Storm & Fire', preset: 'Tempest Split', referenceFamily: false, audioMapping: 'Bass → storm surge · mids → turbulence · treble → lightning'),
  MmsVisualizerScene(index: 26, rendererIndex: 6, engine: 'MMS Organic Garden', name: 'Forest Canopy', preset: 'Emerald Canopy', referenceFamily: false, audioMapping: 'Bass → canopy wave · mids → leaf sway · treble → light shafts'),
  MmsVisualizerScene(index: 27, rendererIndex: 23, engine: 'MMS Organic Garden', name: 'Sakura Garden', preset: 'Petal Drift', referenceFamily: false, audioMapping: 'Bass → branch pulse · mids → petal drift · treble → pollen glints'),
  MmsVisualizerScene(index: 28, rendererIndex: 14, engine: 'MMS Prismatic Architecture', name: 'Neon Dimension', preset: 'Electric Prism', referenceFamily: false, audioMapping: 'Bass → ring pulse · mids → grid phase · treble → scanline sparkle'),
  MmsVisualizerScene(index: 29, rendererIndex: 21, engine: 'MMS Prismatic Architecture', name: 'Electric Storm', preset: 'Plasma Chamber', referenceFamily: false, audioMapping: 'Bass → plasma expansion · mids → filament twist · treble → electric arcs'),
];
