import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:immersa_app/main.dart';
import 'package:immersa_app/models/dsp_model.dart';
import 'package:immersa_app/models/spatial_model.dart';
import 'package:immersa_app/models/stem_model.dart';
import 'package:immersa_app/models/track_metadata.dart';
import 'package:immersa_app/services/audio_player_service.dart';
import 'package:immersa_app/services/library_service.dart';

void main() {
  testWidgets('IMMERSA App loads and displays main navigation', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ImmersaApp());
    await tester.pump(const Duration(milliseconds: 200));

    // Verify Brand title & navigation destinations
    expect(find.text('IMMERSA'), findsWidgets);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Library'), findsWidgets);
    expect(find.text('Audio Lab'), findsWidgets);
    expect(find.text('Spatial 8D'), findsWidgets);
    expect(find.text('AI Studio'), findsWidgets);
  });

  test('AudioPlayerService state machine and DSP switching', () {
    final player = AudioPlayerService();
    expect(player.status, PlaybackStatus.stopped);

    final track = TrackMetadata(
      filePath: 'test.mp3',
      title: 'Test Audio Track',
      artist: 'Test Artist',
      album: 'Test Album',
      genre: 'Testing',
      durationSeconds: 180.0,
      sampleRate: 48000,
      channels: 2,
      formatName: 'MP3',
      hasArtwork: false,
    );

    player.loadTrack(track, autoPlay: false);
    expect(player.currentTrack?.title, 'Test Audio Track');
    expect(player.durationSeconds, 180.0);

    // Test Hi-Fi bit perfect mode
    player.setHifiMode(true);
    expect(player.dspState.hifiMode, true);
    expect(player.spatialState.mode, SpatialModeType.off);

    // Test 10-band EQ presets
    player.setEqPreset(EqPresetType.rock);
    expect(player.dspState.eqPreset, EqPresetType.rock);
    expect(player.dspState.eqGains[0], 4.5);

    // Test 8D Presets
    player.set8dPreset(OrbitPresetType.cinematic);
    expect(player.spatialState.preset, OrbitPresetType.cinematic);
    expect(player.spatialState.orbitSpeedHz, 0.05);

    // Test AI Stem Isolation
    player.setVocalOnly();
    expect(player.stemState.channels[StemIndex.vocals]?.volume, 1.0);
    expect(player.stemState.channels[StemIndex.drums]?.volume, 0.0);

    player.dispose();
  });

  test('LibraryService maintains local tracks and playlists', () {
    final library = LibraryService();

    final track = TrackMetadata(
      filePath: '/storage/emulated/0/Music/Track01.flac',
      title: 'Local Master Track',
      artist: 'Artist',
      album: 'Album',
      genre: 'Audio',
      durationSeconds: 200.0,
      sampleRate: 48000,
      channels: 2,
      formatName: 'FLAC',
      hasArtwork: false,
    );
    library.addTrack(track);
    expect(library.tracks.length, 1);

    library.createPlaylist('Studio Masters Test');
    expect(library.playlists.any((p) => p.name == 'Studio Masters Test'), true);
  });
}
