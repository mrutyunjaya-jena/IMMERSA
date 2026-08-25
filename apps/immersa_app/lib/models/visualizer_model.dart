class VisualizerModel {
  final List<double> spectrum; // 64 frequency bins [0.0, 1.0]
  final List<double> waveform; // 256 waveform points [-1.0, 1.0]
  final double peakL;
  final double peakR;
  final double rmsL;
  final double rmsR;
  final double orbitAzimuthDeg;
  final double orbitDistanceM;

  VisualizerModel({
    required this.spectrum,
    required this.waveform,
    required this.peakL,
    required this.peakR,
    required this.rmsL,
    required this.rmsR,
    required this.orbitAzimuthDeg,
    required this.orbitDistanceM,
  });

  factory VisualizerModel.empty() {
    return VisualizerModel(
      spectrum: List.filled(64, 0.0),
      waveform: List.filled(256, 0.0),
      peakL: 0.0,
      peakR: 0.0,
      rmsL: 0.0,
      rmsR: 0.0,
      orbitAzimuthDeg: 0.0,
      orbitDistanceM: 1.5,
    );
  }

  factory VisualizerModel.fromJson(Map<String, dynamic> json) {
    return VisualizerModel(
      spectrum: (json['spectrum'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          List.filled(64, 0.0),
      waveform: (json['waveform'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          List.filled(256, 0.0),
      peakL: (json['peak_l'] as num?)?.toDouble() ?? 0.0,
      peakR: (json['peak_r'] as num?)?.toDouble() ?? 0.0,
      rmsL: (json['rms_l'] as num?)?.toDouble() ?? 0.0,
      rmsR: (json['rms_r'] as num?)?.toDouble() ?? 0.0,
      orbitAzimuthDeg: (json['orbit_azimuth_deg'] as num?)?.toDouble() ?? 0.0,
      orbitDistanceM: (json['orbit_distance_m'] as num?)?.toDouble() ?? 1.5,
    );
  }
}
