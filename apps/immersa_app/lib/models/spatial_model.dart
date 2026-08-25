enum SpatialModeType {
  off('Off (Bypass)', 'Standard stereo output without spatial processing'),
  stereo('Stereo Natural', 'Natural acoustic soundfield with subtle crossfeed'),
  wide('Expanded Wide', 'Wider soundstage ideal for speakers and headphones'),
  spatial('Spatial 3D', 'Binaural head-related spatial positioning'),
  immersive('Immersive Room', 'Full 3D holographic environment with room reflections'),
  eightD('8D Dynamic Orbit', 'Continuous 360° dynamic rotating orbital audio');

  final String title;
  final String description;
  const SpatialModeType(this.title, this.description);
}

enum OrbitPresetType {
  slowOrbit('Slow Orbit', 'Gentle relaxing 360° pan', 0.08, 2.2),
  fastOrbit('Fast Orbit', 'High-energy fast spinning', 0.35, 1.6),
  wideOrbit('Wide Orbit', 'Expansive panoramic sphere', 0.12, 3.8),
  closeOrbit('Close Orbit', 'Intimate near-head binaural experience', 0.22, 0.9),
  cinematic('Cinematic Sphere', 'Deep theatrical room orbit', 0.05, 4.5),
  extreme('Extreme 8D', 'Rapid multi-axis disorientation orbit', 0.65, 2.8),
  custom('Custom', 'User-defined speed and radius', 0.15, 2.0);

  final String label;
  final String subtitle;
  final double defaultSpeed;
  final double defaultRadius;
  const OrbitPresetType(this.label, this.subtitle, this.defaultSpeed, this.defaultRadius);
}

class SpatialState {
  SpatialModeType mode;
  double orbitSpeedHz; // 0.01 to 2.5 Hz
  double orbitRadiusM; // 0.5 to 6.0 m
  bool clockwise;
  OrbitPresetType preset;
  double staticAzimuthDeg;
  double staticElevationDeg;
  double staticDistanceM;

  SpatialState({
    this.mode = SpatialModeType.off,
    this.orbitSpeedHz = 0.12,
    this.orbitRadiusM = 2.2,
    this.clockwise = true,
    this.preset = OrbitPresetType.slowOrbit,
    this.staticAzimuthDeg = 0.0,
    this.staticElevationDeg = 0.0,
    this.staticDistanceM = 1.5,
  });
}
