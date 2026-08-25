enum EqPresetType {
  flat('Flat'),
  bassBoost('Bass Boost'),
  vocal('Vocal Presence'),
  rock('Rock'),
  pop('Pop'),
  classical('Classical'),
  edm('EDM / Club'),
  hipHop('Hip-Hop'),
  cinema('Cinema / Film'),
  gaming('Gaming 3D'),
  audiophile('Audiophile Clarity'),
  custom('Custom');

  final String label;
  const EqPresetType(this.label);
}

class DspState {
  bool hifiMode;
  bool eqEnabled;
  List<double> eqGains; // 10 bands (-24.0 to +24.0 dB)
  EqPresetType eqPreset;

  bool bassBoostEnabled;
  double bassBoostAmount; // 0.0 to 1.0

  bool trebleBoostEnabled;
  double trebleBoostAmount; // 0.0 to 1.0

  bool stereoWidenerEnabled;
  double stereoWidth; // 0.0 to 2.5

  bool compressorEnabled;
  double compressorThresholdDb; // -60 to 0 dB
  double compressorRatio; // 1.0 to 20.0

  bool limiterEnabled;
  double limiterCeilingDb; // -12 to 0 dB

  bool reverbEnabled;
  double reverbRoomSize; // 0.0 to 1.0
  double reverbWet; // 0.0 to 1.0

  DspState({
    this.hifiMode = false,
    this.eqEnabled = true,
    List<double>? eqGains,
    this.eqPreset = EqPresetType.flat,
    this.bassBoostEnabled = false,
    this.bassBoostAmount = 0.5,
    this.trebleBoostEnabled = false,
    this.trebleBoostAmount = 0.4,
    this.stereoWidenerEnabled = false,
    this.stereoWidth = 1.25,
    this.compressorEnabled = false,
    this.compressorThresholdDb = -18.0,
    this.compressorRatio = 3.5,
    this.limiterEnabled = true,
    this.limiterCeilingDb = -0.1,
    this.reverbEnabled = false,
    this.reverbRoomSize = 0.5,
    this.reverbWet = 0.25,
  }) : eqGains = eqGains ?? List.filled(10, 0.0);

  static const List<String> eqBandLabels = [
    '31 Hz',
    '62 Hz',
    '125 Hz',
    '250 Hz',
    '500 Hz',
    '1 kHz',
    '2 kHz',
    '4 kHz',
    '8 kHz',
    '16 kHz',
  ];
}
