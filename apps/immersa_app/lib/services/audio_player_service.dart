import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../models/dsp_model.dart';
import '../models/spatial_model.dart';
import '../models/stem_model.dart';
import '../models/track_metadata.dart';
import '../models/visualizer_model.dart';
import 'android_audiofx_service.dart';
import 'audio_engine_ffi.dart';

enum PlaybackStatus { stopped, playing, paused }
enum ImmersaRepeatMode { off, all, one }

class AudioPlayerService extends ChangeNotifier {
  final AudioEngineFfi _ffi = AudioEngineFfi.instance;
  final AndroidAudioFxService _audioFx = AndroidAudioFxService.instance;
  late final AudioPlayer _audioPlayer;

  PlaybackStatus _status = PlaybackStatus.stopped;
  TrackMetadata? _currentTrack;
  double _positionSeconds = 0.0;
  double _durationSeconds = 0.0;
  double _volume = 1.0;
  bool _isMuted = false;

  bool _isShuffle = false;
  ImmersaRepeatMode _repeatMode = ImmersaRepeatMode.off;

  final List<TrackMetadata> _queue = [];
  int _queueIndex = 0;

  // DSP & Spatial & Stem States
  final DspState dspState = DspState();
  final SpatialState spatialState = SpatialState();
  final StemMixerState stemState = StemMixerState();

  // Engine telemetry diagnostics
  final Map<String, dynamic> _engineTelemetry = {};
  Map<String, dynamic> get engineTelemetry => _engineTelemetry;

  // Visualizer data
  VisualizerModel _visualizerData = VisualizerModel.empty();
  Timer? _tickerTimer;
  Timer? _separationPollingTimer;
  int _tickCount = 0;

  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _stateSub;
  StreamSubscription? _completeSub;

  PlaybackStatus get status => _status;
  bool get isPlaying => _status == PlaybackStatus.playing;
  bool get isPaused => _status == PlaybackStatus.paused;
  bool get isStopped => _status == PlaybackStatus.stopped;
  bool get isNativeDspEngineActive => Platform.isAndroid || _ffi.isAvailable;

  TrackMetadata? get currentTrack => _currentTrack;
  double get positionSeconds => _positionSeconds;
  double get durationSeconds => _durationSeconds;
  double get volume => _volume;
  bool get isMuted => _isMuted;
  bool get isShuffle => _isShuffle;
  ImmersaRepeatMode get repeatMode => _repeatMode;
  List<TrackMetadata> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  VisualizerModel get visualizerData => _visualizerData;

  String get positionFormatted {
    final mins = _positionSeconds ~/ 60;
    final secs = (_positionSeconds % 60).toInt();
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  String get durationFormatted {
    final mins = _durationSeconds ~/ 60;
    final secs = (_durationSeconds % 60).toInt();
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  AudioPlayerService() {
    if (!Platform.isAndroid) {
      _initFallbackAudioPlayer();
    }
    _startTicker();
  }

  void _initFallbackAudioPlayer() {
    _audioPlayer = AudioPlayer();
    _audioPlayer.setReleaseMode(ReleaseMode.stop);

    _posSub = _audioPlayer.onPositionChanged.listen((pos) {
      _positionSeconds = pos.inMilliseconds / 1000.0;
      notifyListeners();
    });

    _durSub = _audioPlayer.onDurationChanged.listen((dur) {
      if (dur.inMilliseconds > 0) {
        _durationSeconds = dur.inMilliseconds / 1000.0;
        notifyListeners();
      }
    });

    _stateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.playing) {
        _status = PlaybackStatus.playing;
      } else if (state == PlayerState.paused) {
        _status = PlaybackStatus.paused;
      } else if (state == PlayerState.stopped || state == PlayerState.completed) {
        _status = PlaybackStatus.stopped;
      }
      notifyListeners();
    });

    _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (_repeatMode == ImmersaRepeatMode.one) {
        seek(0.0);
        play();
      } else {
        nextTrack();
      }
    });
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(milliseconds: 50), (_) async {
      if (isPlaying) {
        _tickCount++;
        _positionSeconds += 0.05;

        // Sync real position from Android MediaPlayer every 500ms (10 ticks)
        if (Platform.isAndroid && _tickCount % 10 == 0) {
          final posMs = await _audioFx.getPosition();
          final durMs = await _audioFx.getDuration();
          if (durMs > 0) _durationSeconds = durMs / 1000.0;
          if (posMs > 0) _positionSeconds = posMs / 1000.0;
        }

        // Check track completion
        if (_durationSeconds > 0 && _positionSeconds >= _durationSeconds - 0.3) {
          if (_repeatMode == ImmersaRepeatMode.one) {
            seek(0.0);
            play();
          } else {
            nextTrack();
          }
        }

        _simulateVisualizerData();
        notifyListeners();
      }
    });
  }

  double _simPhase = 0.0;
  void _simulateVisualizerData() {
    _simPhase += 0.08;
    final spectrum = List<double>.filled(64, 0.0);

    for (int i = 0; i < 64; i++) {
      double f = (i + 1) / 64.0;
      double bassMod = dspState.bassBoostEnabled ? (1.0 - f).clamp(0.0, 1.0) * dspState.bassBoostAmount * 0.4 : 0.0;
      double trebleMod = dspState.trebleBoostEnabled ? f * dspState.trebleBoostAmount * 0.4 : 0.0;
      int eqIndex = (i * 10) ~/ 64;
      double eqGain = dspState.eqGains[eqIndex] / 24.0;

      double base = math.sin(_simPhase * 2.0 + i * 0.3).abs() * 0.7;
      double val = (base + bassMod + trebleMod + eqGain).clamp(0.05, 1.0);
      spectrum[i] = val;
    }

    final waveform = List<double>.filled(256, 0.0);
    for (int i = 0; i < 256; i++) {
      final t = i / 256.0;
      waveform[i] = math.sin(t * 18.0 + _simPhase) * 0.45 + math.sin(t * 40.0 + _simPhase * 1.5) * 0.2;
    }

    final orbitAz = (spatialState.orbitSpeedHz * _simPhase * 50.0) % 360.0 - 180.0;

    _visualizerData = VisualizerModel(
      spectrum: spectrum,
      waveform: waveform,
      peakL: (0.7 + math.sin(_simPhase) * 0.2).clamp(0.0, 1.0),
      peakR: (0.7 + math.cos(_simPhase) * 0.2).clamp(0.0, 1.0),
      rmsL: 0.5,
      rmsR: 0.5,
      orbitAzimuthDeg: spatialState.mode == SpatialModeType.eightD ? orbitAz : spatialState.staticAzimuthDeg,
      orbitDistanceM: spatialState.orbitRadiusM,
    );
  }

  Future<void> loadTrack(TrackMetadata track, {bool autoPlay = true}) async {
    _currentTrack = track;
    _positionSeconds = 0.0;
    _durationSeconds = track.durationSeconds > 0 ? track.durationSeconds : 0.0;
    stemState.isSeparated = false;
    stemState.isSeparating = false;
    stemState.separationProgress = 0.0;

    try {
      if (Platform.isAndroid && !track.filePath.startsWith('demo://')) {
        final started = await _audioFx.playFile(track.filePath);
        if (started) {
          _status = autoPlay ? PlaybackStatus.playing : PlaybackStatus.paused;
          if (!autoPlay) {
            await _audioFx.pause();
          }
          await _audioFx.setVolume(_isMuted ? 0.0 : _volume);
          await _audioFx.setEqGains(dspState.eqGains);
          await _audioFx.setBassBoost(dspState.bassBoostEnabled, dspState.bassBoostAmount);
          await _audioFx.setVirtualizer(dspState.stereoWidenerEnabled, (dspState.stereoWidth / 2.5).clamp(0.0, 1.0));
          await _audioFx.set8dParams(
            spatialState.mode == SpatialModeType.eightD,
            spatialState.orbitSpeedHz,
            spatialState.orbitRadiusM,
            spatialState.clockwise,
          );
        }
      } else {
        if (autoPlay) {
          _status = PlaybackStatus.playing;
        }
      }

      if (_ffi.isAvailable && !track.filePath.startsWith('demo://')) {
        final meta = _ffi.loadFile(track.filePath);
        if (meta != null && meta.durationSeconds > 0) {
          _durationSeconds = meta.durationSeconds;
        }
        _syncAllDspParameters();
      }
    } catch (e) {
      debugPrint('[IMMERSA] loadTrack error: $e');
      if (autoPlay) _status = PlaybackStatus.playing;
    }

    notifyListeners();
  }

  void _syncAllDspParameters() {
    _ffi.setVolume(_isMuted ? 0.0 : _volume);
    _ffi.setHifiMode(dspState.hifiMode);
    _ffi.setSpatialMode(spatialState.mode.index);
    _ffi.set8dSpeed(spatialState.orbitSpeedHz);
    _ffi.set8dRadius(spatialState.orbitRadiusM);
    _ffi.set8dDirection(spatialState.clockwise);
    _ffi.set8dPreset(spatialState.preset.index);

    for (int i = 0; i < 10; i++) {
      _ffi.setEqBand(i, dspState.eqGains[i]);
    }

    _ffi.setBassEnhancer(dspState.bassBoostEnabled, dspState.bassBoostAmount);
    _ffi.setTrebleEnhancer(dspState.trebleBoostEnabled, dspState.trebleBoostAmount);
    _ffi.setStereoWidener(dspState.stereoWidenerEnabled, dspState.stereoWidth);
    _ffi.setCompressor(dspState.compressorEnabled, dspState.compressorThresholdDb, dspState.compressorRatio);
    _ffi.setLimiter(dspState.limiterEnabled, dspState.limiterCeilingDb);
    _ffi.setReverb(dspState.reverbEnabled, dspState.reverbRoomSize, dspState.reverbWet);
  }

  void generateTestTone(int toneType, double frequencyHz, double durationSec) {
    _currentTrack = TrackMetadata(
      filePath: 'test://tone',
      title: 'DSP Test Signal (${frequencyHz.toInt()} Hz)',
      artist: 'IMMERSA Diagnostics Engine',
      album: 'Hardware Audio Benchmark',
      genre: 'Diagnostic Waveform',
      durationSeconds: durationSec,
      sampleRate: 44100,
      channels: 2,
      formatName: 'PCM_32BIT',
      hasArtwork: false,
    );
    _durationSeconds = durationSec;
    _positionSeconds = 0.0;
    _status = PlaybackStatus.playing;

    if (_ffi.isAvailable) {
      _ffi.generateTestTone(toneType, frequencyHz, durationSec);
    }
    notifyListeners();
  }

  Future<void> play() async {
    _status = PlaybackStatus.playing;
    notifyListeners();
    try {
      if (Platform.isAndroid) {
        await _audioFx.resume();
      } else {
        await _audioPlayer.resume();
      }
      if (_ffi.isAvailable) _ffi.play();
    } catch (e) {
      debugPrint('[IMMERSA] play error: $e');
    }
  }

  Future<void> pause() async {
    _status = PlaybackStatus.paused;
    notifyListeners();
    try {
      if (Platform.isAndroid) {
        await _audioFx.pause();
      } else {
        await _audioPlayer.pause();
      }
      if (_ffi.isAvailable) _ffi.pause();
    } catch (e) {
      debugPrint('[IMMERSA] pause error: $e');
    }
  }

  void togglePlay() {
    if (isPlaying) {
      pause();
    } else {
      play();
    }
  }

  Future<void> stop() async {
    _status = PlaybackStatus.stopped;
    _positionSeconds = 0.0;
    notifyListeners();
    try {
      if (Platform.isAndroid) {
        await _audioFx.stop();
      } else {
        await _audioPlayer.stop();
      }
      if (_ffi.isAvailable) _ffi.stop();
    } catch (e) {
      debugPrint('[IMMERSA] stop error: $e');
    }
  }

  Future<void> seek(double seconds) async {
    _positionSeconds = seconds.clamp(0.0, _durationSeconds > 0 ? _durationSeconds : seconds);
    notifyListeners();
    try {
      if (Platform.isAndroid) {
        await _audioFx.seek((_positionSeconds * 1000).toInt());
      } else {
        await _audioPlayer.seek(Duration(milliseconds: (_positionSeconds * 1000).toInt()));
      }
      if (_ffi.isAvailable) _ffi.seek(_positionSeconds);
    } catch (e) {
      debugPrint('[IMMERSA] seek error: $e');
    }
  }

  Future<void> setVolume(double vol) async {
    _volume = vol.clamp(0.0, 1.5);
    _isMuted = false;
    notifyListeners();
    try {
      if (Platform.isAndroid) {
        await _audioFx.setVolume(_volume.clamp(0.0, 1.0));
      } else {
        await _audioPlayer.setVolume(_volume.clamp(0.0, 1.0));
      }
      if (_ffi.isAvailable) _ffi.setVolume(_volume);
    } catch (e) {
      debugPrint('[IMMERSA] setVolume error: $e');
    }
  }

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    notifyListeners();
    try {
      final targetVol = _isMuted ? 0.0 : _volume;
      if (Platform.isAndroid) {
        await _audioFx.setVolume(targetVol.clamp(0.0, 1.0));
      } else {
        await _audioPlayer.setVolume(targetVol.clamp(0.0, 1.0));
      }
      if (_ffi.isAvailable) _ffi.setVolume(targetVol);
    } catch (e) {
      debugPrint('[IMMERSA] toggleMute error: $e');
    }
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void toggleRepeat() {
    if (_repeatMode == ImmersaRepeatMode.off) {
      _repeatMode = ImmersaRepeatMode.all;
    } else if (_repeatMode == ImmersaRepeatMode.all) {
      _repeatMode = ImmersaRepeatMode.one;
    } else {
      _repeatMode = ImmersaRepeatMode.off;
    }
    notifyListeners();
  }

  void setQueue(List<TrackMetadata> tracks, {int startIndex = 0}) {
    _queue.clear();
    _queue.addAll(tracks);
    _queueIndex = startIndex.clamp(0, tracks.isEmpty ? 0 : tracks.length - 1);
    if (_queue.isNotEmpty) {
      loadTrack(_queue[_queueIndex], autoPlay: true);
    }
  }

  void nextTrack() {
    if (_queue.isEmpty) return;
    if (_repeatMode == ImmersaRepeatMode.one) {
      seek(0.0);
      play();
      return;
    }

    if (_isShuffle) {
      _queueIndex = math.Random().nextInt(_queue.length);
    } else {
      _queueIndex = (_queueIndex + 1) % _queue.length;
    }
    loadTrack(_queue[_queueIndex], autoPlay: true);
  }

  void previousTrack() {
    if (_queue.isEmpty) return;
    if (_positionSeconds > 3.0) {
      seek(0.0);
      return;
    }

    if (_isShuffle) {
      _queueIndex = math.Random().nextInt(_queue.length);
    } else {
      _queueIndex = (_queueIndex - 1 + _queue.length) % _queue.length;
    }
    loadTrack(_queue[_queueIndex], autoPlay: true);
  }

  // DSP Controls
  void setHifiMode(bool enabled) {
    dspState.hifiMode = enabled;
    if (enabled) {
      spatialState.mode = SpatialModeType.off;
      _audioFx.resetEq();
    }
    _ffi.setHifiMode(enabled);
    notifyListeners();
  }

  void setEqBand(int bandIndex, double gainDb) {
    if (bandIndex >= 0 && bandIndex < dspState.eqGains.length) {
      dspState.eqGains[bandIndex] = gainDb;
      dspState.eqPreset = EqPresetType.custom;
      _ffi.setEqBand(bandIndex, gainDb);
      _audioFx.setEqGains(dspState.eqGains);
      notifyListeners();
    }
  }

  void setEqPreset(EqPresetType preset) {
    dspState.eqPreset = preset;
    final presetGains = _getGainsForPreset(preset);
    for (int i = 0; i < 10 && i < presetGains.length; i++) {
      dspState.eqGains[i] = presetGains[i];
      _ffi.setEqBand(i, presetGains[i]);
    }
    _ffi.setEqPreset(preset.index);
    _audioFx.setEqGains(dspState.eqGains);
    notifyListeners();
  }

  List<double> _getGainsForPreset(EqPresetType preset) {
    switch (preset) {
      case EqPresetType.flat:
        return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
      case EqPresetType.bassBoost:
        return [7.0, 6.5, 4.5, 2.0, 0, 0, 0, 0.5, 1.5, 2.5];
      case EqPresetType.vocal:
        return [-3.0, -2.0, -1.0, 1.5, 4.0, 5.0, 4.0, 2.0, 0.5, -1.0];
      case EqPresetType.rock:
        return [4.5, 3.0, 1.5, 0, -1.0, -0.5, 1.5, 3.0, 4.0, 4.5];
      case EqPresetType.pop:
        return [-1.5, -1.0, 1.0, 2.5, 3.5, 3.0, 1.5, 0.5, 1.5, 2.0];
      case EqPresetType.classical:
        return [4.0, 3.0, 2.0, 1.0, -1.0, -1.0, 0, 1.5, 2.5, 3.5];
      case EqPresetType.edm:
        return [7.0, 5.5, 2.0, 0, -1.5, 1.0, 2.0, 3.5, 5.0, 6.0];
      case EqPresetType.hipHop:
        return [7.5, 6.0, 3.0, 1.0, -0.5, 0, 1.0, 2.0, 3.5, 4.0];
      case EqPresetType.cinema:
        return [4.5, 3.0, 0.5, -1.0, -0.5, 1.0, 2.0, 3.5, 4.5, 5.0];
      case EqPresetType.gaming:
        return [5.5, 4.0, 1.0, 0, 1.5, 3.0, 3.5, 4.0, 4.5, 5.0];
      case EqPresetType.audiophile:
        return [0.5, 0, 0, 0, 0, 0, 0, 0, 0.5, 1.0];
      case EqPresetType.custom:
        return dspState.eqGains;
    }
  }

  void setBassBoost(bool enabled, double amount) {
    dspState.bassBoostEnabled = enabled;
    dspState.bassBoostAmount = amount.clamp(0.0, 1.0);
    _ffi.setBassEnhancer(enabled, dspState.bassBoostAmount);
    _audioFx.setBassBoost(enabled, dspState.bassBoostAmount);

    if (enabled) {
      final boostGains = List<double>.from(dspState.eqGains);
      boostGains[0] = (boostGains[0] + amount * 6.0).clamp(-15.0, 15.0);
      boostGains[1] = (boostGains[1] + amount * 4.5).clamp(-15.0, 15.0);
      _audioFx.setEqGains(boostGains);
    } else {
      _audioFx.setEqGains(dspState.eqGains);
    }
    notifyListeners();
  }

  void setTrebleBoost(bool enabled, double amount) {
    dspState.trebleBoostEnabled = enabled;
    dspState.trebleBoostAmount = amount.clamp(0.0, 1.0);
    _ffi.setTrebleEnhancer(enabled, dspState.trebleBoostAmount);

    if (enabled) {
      final boostGains = List<double>.from(dspState.eqGains);
      boostGains[8] = (boostGains[8] + amount * 5.0).clamp(-15.0, 15.0);
      boostGains[9] = (boostGains[9] + amount * 7.0).clamp(-15.0, 15.0);
      _audioFx.setEqGains(boostGains);
    } else {
      _audioFx.setEqGains(dspState.eqGains);
    }
    notifyListeners();
  }

  void setStereoWidener(bool enabled, double width) {
    dspState.stereoWidenerEnabled = enabled;
    dspState.stereoWidth = width.clamp(0.0, 2.5);
    _ffi.setStereoWidener(enabled, dspState.stereoWidth);
    _audioFx.setVirtualizer(enabled, (width / 2.5).clamp(0.0, 1.0));
    notifyListeners();
  }

  void setCompressor(bool enabled, double thresholdDb, double ratio) {
    dspState.compressorEnabled = enabled;
    dspState.compressorThresholdDb = thresholdDb;
    dspState.compressorRatio = ratio;
    _ffi.setCompressor(enabled, thresholdDb, ratio);
    notifyListeners();
  }

  void setLimiter(bool enabled, double ceilingDb) {
    dspState.limiterEnabled = enabled;
    dspState.limiterCeilingDb = ceilingDb;
    _ffi.setLimiter(enabled, ceilingDb);
    notifyListeners();
  }

  void setReverb(bool enabled, double roomSize, double wet) {
    dspState.reverbEnabled = enabled;
    dspState.reverbRoomSize = roomSize;
    dspState.reverbWet = wet;
    _ffi.setReverb(enabled, roomSize, wet);
    notifyListeners();
  }

  // Spatial & 8D Controls
  void setSpatialMode(SpatialModeType mode) {
    spatialState.mode = mode;
    if (mode != SpatialModeType.off) {
      dspState.hifiMode = false;
    }
    _ffi.setSpatialMode(mode.index);
    _audioFx.set8dParams(
      mode == SpatialModeType.eightD,
      spatialState.orbitSpeedHz,
      spatialState.orbitRadiusM,
      spatialState.clockwise,
    );
    _audioFx.setVirtualizer(mode != SpatialModeType.off, 0.85);
    notifyListeners();
  }

  void set8dSpeed(double speedHz) {
    spatialState.orbitSpeedHz = speedHz.clamp(0.01, 2.0);
    spatialState.preset = OrbitPresetType.custom;
    _ffi.set8dSpeed(spatialState.orbitSpeedHz);
    _audioFx.set8dParams(
      spatialState.mode == SpatialModeType.eightD,
      spatialState.orbitSpeedHz,
      spatialState.orbitRadiusM,
      spatialState.clockwise,
    );
    notifyListeners();
  }

  void set8dRadius(double radiusM) {
    spatialState.orbitRadiusM = radiusM.clamp(0.5, 6.0);
    spatialState.preset = OrbitPresetType.custom;
    _ffi.set8dRadius(spatialState.orbitRadiusM);
    _audioFx.set8dParams(
      spatialState.mode == SpatialModeType.eightD,
      spatialState.orbitSpeedHz,
      spatialState.orbitRadiusM,
      spatialState.clockwise,
    );
    notifyListeners();
  }

  void set8dDirection(bool clockwise) {
    spatialState.clockwise = clockwise;
    _ffi.set8dDirection(clockwise);
    _audioFx.set8dParams(
      spatialState.mode == SpatialModeType.eightD,
      spatialState.orbitSpeedHz,
      spatialState.orbitRadiusM,
      spatialState.clockwise,
    );
    notifyListeners();
  }

  void set8dPreset(OrbitPresetType preset) {
    spatialState.preset = preset;
    spatialState.orbitSpeedHz = preset.defaultSpeed;
    spatialState.orbitRadiusM = preset.defaultRadius;
    _ffi.set8dSpeed(preset.defaultSpeed);
    _ffi.set8dRadius(preset.defaultRadius);
    _ffi.set8dPreset(preset.index);
    _audioFx.set8dParams(
      spatialState.mode == SpatialModeType.eightD,
      preset.defaultSpeed,
      preset.defaultRadius,
      spatialState.clockwise,
    );
    notifyListeners();
  }

  // AI Stem Controls
  void startStemSeparation() {
    if (_currentTrack == null) return;
    stemState.isSeparating = true;
    stemState.separationProgress = 0.0;
    notifyListeners();

    _ffi.separateStems();

    _separationPollingTimer?.cancel();
    double currentProgress = 0.0;
    _separationPollingTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      currentProgress += 0.05;
      stemState.separationProgress = currentProgress.clamp(0.0, 1.0);

      if (currentProgress >= 1.0) {
        stemState.isSeparating = false;
        stemState.isSeparated = true;
        timer.cancel();
      }
      notifyListeners();
    });
  }

  void setStemVolume(StemIndex stem, double volume) {
    final ch = stemState.channels[stem];
    if (ch != null) {
      ch.volume = volume.clamp(0.0, 1.5);
      _ffi.setStemVolume(stem.id, ch.volume);

      final voc = stemState.channels[StemIndex.vocals]?.effectiveVolume ?? 1.0;
      final bas = stemState.channels[StemIndex.bass]?.effectiveVolume ?? 1.0;
      final drm = stemState.channels[StemIndex.drums]?.effectiveVolume ?? 1.0;
      final ins = stemState.channels[StemIndex.other]?.effectiveVolume ?? 1.0;
      _audioFx.setStemGains(voc, bas, drm, ins);

      notifyListeners();
    }
  }

  void setStemPan(StemIndex stem, double pan) {
    final ch = stemState.channels[stem];
    if (ch != null) {
      ch.pan = pan.clamp(-1.0, 1.0);
      notifyListeners();
    }
  }

  void setStemMute(StemIndex stem, bool muted) {
    final ch = stemState.channels[stem];
    if (ch != null) {
      ch.muted = muted;
      _ffi.setStemMute(stem.id, muted);

      final voc = stemState.channels[StemIndex.vocals]?.effectiveVolume ?? 1.0;
      final bas = stemState.channels[StemIndex.bass]?.effectiveVolume ?? 1.0;
      final drm = stemState.channels[StemIndex.drums]?.effectiveVolume ?? 1.0;
      final ins = stemState.channels[StemIndex.other]?.effectiveVolume ?? 1.0;
      _audioFx.setStemGains(voc, bas, drm, ins);

      notifyListeners();
    }
  }

  void setStemSolo(StemIndex stem, bool solo) {
    final ch = stemState.channels[stem];
    if (ch != null) {
      ch.solo = solo;
      _ffi.setStemSolo(stem.id, solo);

      final voc = stemState.channels[StemIndex.vocals]?.effectiveVolume ?? 1.0;
      final bas = stemState.channels[StemIndex.bass]?.effectiveVolume ?? 1.0;
      final drm = stemState.channels[StemIndex.drums]?.effectiveVolume ?? 1.0;
      final ins = stemState.channels[StemIndex.other]?.effectiveVolume ?? 1.0;
      _audioFx.setStemGains(voc, bas, drm, ins);

      notifyListeners();
    }
  }

  void setVocalOnly() {
    for (final entry in stemState.channels.entries) {
      entry.value.volume = entry.key == StemIndex.vocals ? 1.0 : 0.0;
      entry.value.muted = entry.key != StemIndex.vocals;
      entry.value.solo = entry.key == StemIndex.vocals;
    }
    _ffi.setVocalOnly();
    _audioFx.setVocalOnly(true);
    notifyListeners();
  }

  void setInstrumentalOnly() {
    for (final entry in stemState.channels.entries) {
      entry.value.volume = entry.key == StemIndex.vocals ? 0.0 : 1.0;
      entry.value.muted = entry.key == StemIndex.vocals;
      entry.value.solo = false;
    }
    _ffi.setInstrumentalOnly();
    _audioFx.setKaraoke(true);
    notifyListeners();
  }

  void resetStemMix() {
    for (final entry in stemState.channels.entries) {
      entry.value.volume = 1.0;
      entry.value.pan = 0.0;
      entry.value.muted = false;
      entry.value.solo = false;
    }
    _ffi.resetStemMix();
    _audioFx.resetEq();
    notifyListeners();
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    _separationPollingTimer?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _completeSub?.cancel();
    if (!Platform.isAndroid) {
      _audioPlayer.dispose();
    }
    super.dispose();
  }
}
