/// Nineteen MMS visualizer engines with two unique scene presets each.
/// The first eleven families are inspired by Vizz.fm's public gallery; the
/// final eight are original MMS engines. Renderer indices target the 38
/// separate compositions in shaders/mms_visualizer.frag.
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
  'MMS Aurora Reactor',
  'MMS Quantum Garden',
  'MMS Tidal Nebula',
  'MMS Galactic Disco',
];

const mmsVisualizerScenes = <MmsVisualizerScene>[
  MmsVisualizerScene(index: 0, rendererIndex: 20, engine: 'Mesh Grid', name: 'Desert Dunes', preset: 'Sand Ridge', referenceFamily: true, audioMapping: 'Bass → terrain height · mids → ridge motion · treble → surface glints'),
  MmsVisualizerScene(index: 1, rendererIndex: 22, engine: 'Mesh Grid', name: 'Forest Canopy', preset: 'Canopy Terrain', referenceFamily: true, audioMapping: 'Bass → canopy depth · mids → leaf sway · treble → light flecks'),
  MmsVisualizerScene(index: 2, rendererIndex: 1, engine: 'Equalizer Rings', name: 'Cosmic Collision', preset: 'Twin Impact', referenceFamily: true, audioMapping: 'Bass → ring expansion · mids → orbit phase · treble → impact sparks'),
  MmsVisualizerScene(index: 3, rendererIndex: 16, engine: 'Equalizer Rings', name: 'Lunar Eclipse', preset: 'Corona Halo', referenceFamily: true, audioMapping: 'Bass → eclipse corona · mids → arc rotation · treble → rim shimmer'),
  MmsVisualizerScene(index: 4, rendererIndex: 8, engine: 'Wavy Form', name: 'Liquid Dreams', preset: 'Silk Current', referenceFamily: true, audioMapping: 'Bass → broad folds · mids → wave bending · treble → fine ripples'),
  MmsVisualizerScene(index: 5, rendererIndex: 19, engine: 'Wavy Form', name: 'Waterfall', preset: 'Falling Light', referenceFamily: true, audioMapping: 'Bass → flow volume · mids → stream sway · treble → droplets'),
  MmsVisualizerScene(index: 6, rendererIndex: 13, engine: 'Textured Sphere', name: 'Crystal Cave', preset: 'Faceted Orb', referenceFamily: true, audioMapping: 'Bass → sphere deformation · mids → refraction · treble → crystal glints'),
  MmsVisualizerScene(index: 7, rendererIndex: 29, engine: 'Textured Sphere', name: 'Fractal Bloom', preset: 'Compound Bloom', referenceFamily: true, audioMapping: 'Bass → bloom scale · mids → branch phase · treble → micro detail'),
  MmsVisualizerScene(index: 8, rendererIndex: 9, engine: 'Dot Grid', name: 'NeuroFocus', preset: 'Synapse Lattice', referenceFamily: true, audioMapping: 'Bass → lattice depth · mids → pattern phase · treble → synapse sparks'),
  MmsVisualizerScene(index: 9, rendererIndex: 7, engine: 'Dot Grid', name: 'Neon Dimension', preset: 'Neon Dot Field', referenceFamily: true, audioMapping: 'Bass → grid pulse · mids → cell movement · treble → scanline sparkle'),
  MmsVisualizerScene(index: 10, rendererIndex: 11, engine: 'Particle Dance', name: 'Nebula Drift', preset: 'Particle Cathedral', referenceFamily: true, audioMapping: 'Bass → particle density · mids → cloud drift · treble → star sparkle'),
  MmsVisualizerScene(index: 11, rendererIndex: 18, engine: 'Particle Dance', name: 'Coral Reef', preset: 'Bioluminescent Swarm', referenceFamily: true, audioMapping: 'Bass → coral pulse · mids → current flow · treble → organism glow'),
  MmsVisualizerScene(index: 12, rendererIndex: 2, engine: 'Audio Tunnel', name: 'Space Journey', preset: 'Warp Corridor', referenceFamily: true, audioMapping: 'Bass → tunnel depth · mids → twist · treble → star streaks'),
  MmsVisualizerScene(index: 13, rendererIndex: 12, engine: 'Audio Tunnel', name: 'Quantum Tunnel', preset: 'Prism Passage', referenceFamily: true, audioMapping: 'Bass → tunnel pulse · mids → spiral geometry · treble → edge glints'),
  MmsVisualizerScene(index: 14, rendererIndex: 27, engine: 'Frequency Hallway', name: 'Holographic City', preset: 'Neon Frequency Hall', referenceFamily: true, audioMapping: 'Bass → building scale · mids → corridor parallax · treble → window lights'),
  MmsVisualizerScene(index: 15, rendererIndex: 28, engine: 'Frequency Hallway', name: 'Cyberpunk Streets', preset: 'Rainlight Avenue', referenceFamily: true, audioMapping: 'Bass → road pulse · mids → sign motion · treble → rain streaks'),
  MmsVisualizerScene(index: 16, rendererIndex: 24, engine: 'Polar Curves', name: 'Sacred Geometry', preset: 'Polar Observatory', referenceFamily: true, audioMapping: 'Bass → petal radius · mids → curve rotation · treble → fine traces'),
  MmsVisualizerScene(index: 17, rendererIndex: 25, engine: 'Polar Curves', name: 'Mandala', preset: 'Lotus Curves', referenceFamily: true, audioMapping: 'Bass → petal bloom · mids → symmetry phase · treble → ring detail'),
  MmsVisualizerScene(index: 18, rendererIndex: 15, engine: 'Light Fall', name: 'Solar Flare', preset: 'Solar Cascade', referenceFamily: true, audioMapping: 'Bass → flare expansion · mids → arc flow · treble → sparks'),
  MmsVisualizerScene(index: 19, rendererIndex: 10, engine: 'Light Fall', name: 'Aurora Borealis', preset: 'Northern Lightfall', referenceFamily: true, audioMapping: 'Bass → curtain lift · mids → ribbon sway · treble → shimmer'),
  MmsVisualizerScene(index: 20, rendererIndex: 26, engine: 'Bug Eyed', name: 'Prism Portal', preset: 'Refractive Eye', referenceFamily: true, audioMapping: 'Bass → lens radius · mids → facet rotation · treble → spectral edges'),
  MmsVisualizerScene(index: 21, rendererIndex: 4, engine: 'Bug Eyed', name: 'Storm & Fire', preset: 'Electric Flame', referenceFamily: true, audioMapping: 'Bass → flame height · mids → turbulence · treble → lightning filaments'),
  MmsVisualizerScene(index: 22, rendererIndex: 0, engine: 'MMS Cosmic Field', name: 'Galaxy Universe', preset: 'Deep Spiral', referenceFamily: false, audioMapping: 'Bass → arm density · mids → orbital drift · treble → stars'),
  MmsVisualizerScene(index: 23, rendererIndex: 5, engine: 'MMS Cosmic Field', name: 'Swargaloka', preset: 'Celestial Temple', referenceFamily: false, audioMapping: 'Bass → radial rays · mids → veil motion · treble → sacred glints'),
  MmsVisualizerScene(index: 24, rendererIndex: 3, engine: 'MMS Oceanic Forms', name: 'Ocean World', preset: 'Liquid Horizon', referenceFamily: false, audioMapping: 'Bass → ocean swell · mids → current flow · treble → foam/caustics'),
  MmsVisualizerScene(index: 25, rendererIndex: 17, engine: 'MMS Oceanic Forms', name: 'Deep Sea', preset: 'Abyssal Current', referenceFamily: false, audioMapping: 'Bass → deep swell · mids → current flow · treble → bioluminescence'),
  MmsVisualizerScene(index: 26, rendererIndex: 6, engine: 'MMS Organic Garden', name: 'Nature World', preset: 'Emerald Canopy', referenceFamily: false, audioMapping: 'Bass → hill pulse · mids → canopy sway · treble → firefly glints'),
  MmsVisualizerScene(index: 27, rendererIndex: 23, engine: 'MMS Organic Garden', name: 'Sakura Garden', preset: 'Petal Drift', referenceFamily: false, audioMapping: 'Bass → branch pulse · mids → petal drift · treble → pollen glints'),
  MmsVisualizerScene(index: 28, rendererIndex: 14, engine: 'MMS Prismatic Architecture', name: 'Electric Storm', preset: 'Plasma Chamber', referenceFamily: false, audioMapping: 'Bass → plasma expansion · mids → filament twist · treble → electric arcs'),
  MmsVisualizerScene(index: 29, rendererIndex: 21, engine: 'MMS Prismatic Architecture', name: 'Volcanic Core', preset: 'Molten Architecture', referenceFamily: false, audioMapping: 'Bass → molten bulge · mids → heat waves · treble → embers'),
  MmsVisualizerScene(index: 30, rendererIndex: 30, engine: 'MMS Aurora Reactor', name: 'Magnetic Veil', preset: 'Braided Plasma', referenceFamily: false, audioMapping: 'Bass → magnetic curtain amplitude · mids → field braiding · treble → plasma filaments'),
  MmsVisualizerScene(index: 31, rendererIndex: 31, engine: 'MMS Aurora Reactor', name: 'Polar Crown', preset: 'Magnetosphere', referenceFamily: false, audioMapping: 'Bass → aurora arc radius · mids → polar field rotation · treble → crown rays'),
  MmsVisualizerScene(index: 32, rendererIndex: 32, engine: 'MMS Quantum Garden', name: 'Probability Bloom', preset: 'Entangled Petals', referenceFamily: false, audioMapping: 'Bass → probability cloud density · mids → orbital phase · treble → pollen nodes'),
  MmsVisualizerScene(index: 33, rendererIndex: 33, engine: 'MMS Quantum Garden', name: 'Quantum Lotus', preset: 'Entangled Lattice', referenceFamily: false, audioMapping: 'Bass → lotus expansion · mids → lattice interference · treble → quantum nodes'),
  MmsVisualizerScene(index: 34, rendererIndex: 34, engine: 'MMS Tidal Nebula', name: 'Nebula Tide', preset: 'Fluid Interstellar', referenceFamily: false, audioMapping: 'Bass → tidal swell · mids → fluid current · treble → foam and dust'),
  MmsVisualizerScene(index: 35, rendererIndex: 35, engine: 'MMS Tidal Nebula', name: 'Abyssal Vortex', preset: 'Deep Spiral', referenceFamily: false, audioMapping: 'Bass → vortex core · mids → spiral stream · treble → stellar particles'),
  MmsVisualizerScene(index: 36, rendererIndex: 0, engine: 'MMS Cosmic Field', name: 'Galactic Disco', preset: 'Green Planet Party', referenceFamily: false, audioMapping: 'Bass → dancer bounce and disco pulses · mids → arm/leg choreography · treble → party lights and cigarette smoke'),
  MmsVisualizerScene(index: 36, rendererIndex: 36, engine: 'MMS Galactic Disco', name: 'Orbital Dancefloor', preset: 'Stellar Party', referenceFamily: false, audioMapping: 'Bass → dancer bounce and sun pulse · mids → limb choreography and orbit speed · treble → stars and laser sparks'),
  MmsVisualizerScene(index: 37, rendererIndex: 37, engine: 'MMS Galactic Disco', name: 'Planet Party', preset: 'Stickman Rave', referenceFamily: false, audioMapping: 'Bass → synchronized jumps · mids → arm and leg dance · treble → disco beams and smoke glints'),
];
