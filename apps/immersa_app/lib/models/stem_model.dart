import 'package:flutter/material.dart';

enum StemIndex {
  vocals(0, 'Vocals', 'Lead & backing vocal elements', Icons.mic, Color(0xFFFF2A85)),
  drums(1, 'Drums', 'Percussion, kick, snare & cymbals', Icons.album, Color(0xFFFFB703)),
  bass(2, 'Bass', 'Sub-bass, bassline & low synth', Icons.graphic_eq, Color(0xFF00F5A0)),
  other(3, 'Other', 'Guitars, keys, synth & ambience', Icons.piano, Color(0xFF00F2FE));

  final int id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  const StemIndex(this.id, this.title, this.description, this.icon, this.color);
}

class StemChannelState {
  final StemIndex stem;
  double volume; // 0.0 to 1.5
  double pan; // -1.0 to +1.0
  bool muted;
  bool solo;

  double get effectiveVolume => muted ? 0.0 : volume;

  StemChannelState({
    required this.stem,
    this.volume = 1.0,
    this.pan = 0.0,
    this.muted = false,
    this.solo = false,
  });
}

class StemMixerState {
  bool isSeparated;
  bool isSeparating;
  double separationProgress; // 0.0 to 1.0
  final Map<StemIndex, StemChannelState> channels;

  StemMixerState({
    this.isSeparated = false,
    this.isSeparating = false,
    this.separationProgress = 0.0,
    Map<StemIndex, StemChannelState>? channels,
  }) : channels = channels ?? {
          StemIndex.vocals: StemChannelState(stem: StemIndex.vocals),
          StemIndex.drums: StemChannelState(stem: StemIndex.drums),
          StemIndex.bass: StemChannelState(stem: StemIndex.bass),
          StemIndex.other: StemChannelState(stem: StemIndex.other),
        };
}
