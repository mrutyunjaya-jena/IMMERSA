import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import '../models/track_metadata.dart';
import '../models/visualizer_model.dart';

typedef ImmersaEngineCreateC = ffi.Pointer<ffi.Void> Function();
typedef ImmersaEngineCreateDart = ffi.Pointer<ffi.Void> Function();

typedef ImmersaEngineDestroyC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaEngineDestroyDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaLoadFileC = ffi.Pointer<Utf8> Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<Utf8>);
typedef ImmersaLoadFileDart = ffi.Pointer<Utf8> Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<Utf8>);

typedef ImmersaPlayC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaPlayDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaPauseC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaPauseDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaStopC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaStopDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaSeekC = ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Double);
typedef ImmersaSeekDart = void Function(ffi.Pointer<ffi.Void>, double);

typedef ImmersaSetVolumeC = ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Float);
typedef ImmersaSetVolumeDart = void Function(ffi.Pointer<ffi.Void>, double);

typedef ImmersaSetHifiModeC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool);
typedef ImmersaSetHifiModeDart = void Function(ffi.Pointer<ffi.Void>, bool);

typedef ImmersaSetSpatialModeC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32);
typedef ImmersaSetSpatialModeDart = void Function(ffi.Pointer<ffi.Void>, int);

typedef ImmersaSet8dSpeedC = ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Float);
typedef ImmersaSet8dSpeedDart = void Function(ffi.Pointer<ffi.Void>, double);

typedef ImmersaSet8dRadiusC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Float);
typedef ImmersaSet8dRadiusDart = void Function(ffi.Pointer<ffi.Void>, double);

typedef ImmersaSet8dDirectionC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool);
typedef ImmersaSet8dDirectionDart = void Function(ffi.Pointer<ffi.Void>, bool);

typedef ImmersaSet8dPresetC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32);
typedef ImmersaSet8dPresetDart = void Function(ffi.Pointer<ffi.Void>, int);

typedef ImmersaSetEqBandC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Size, ffi.Float);
typedef ImmersaSetEqBandDart = void Function(
    ffi.Pointer<ffi.Void>, int, double);

typedef ImmersaSetEqPresetC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32);
typedef ImmersaSetEqPresetDart = void Function(ffi.Pointer<ffi.Void>, int);

typedef ImmersaSetBassC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool, ffi.Float);
typedef ImmersaSetBassDart = void Function(ffi.Pointer<ffi.Void>, bool, double);

typedef ImmersaSetTrebleC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool, ffi.Float);
typedef ImmersaSetTrebleDart = void Function(
    ffi.Pointer<ffi.Void>, bool, double);

typedef ImmersaSetWidenerC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool, ffi.Float);
typedef ImmersaSetWidenerDart = void Function(
    ffi.Pointer<ffi.Void>, bool, double);

typedef ImmersaSetCompressorC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool, ffi.Float, ffi.Float);
typedef ImmersaSetCompressorDart = void Function(
    ffi.Pointer<ffi.Void>, bool, double, double);

typedef ImmersaSetLimiterC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool, ffi.Float);
typedef ImmersaSetLimiterDart = void Function(
    ffi.Pointer<ffi.Void>, bool, double);

typedef ImmersaSetReverbC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Bool, ffi.Float, ffi.Float);
typedef ImmersaSetReverbDart = void Function(
    ffi.Pointer<ffi.Void>, bool, double, double);

typedef ImmersaSeparateStemsC = ffi.Bool Function(ffi.Pointer<ffi.Void>);
typedef ImmersaSeparateStemsDart = bool Function(ffi.Pointer<ffi.Void>);

typedef ImmersaGetSeparationProgressC = ffi.Float Function(
    ffi.Pointer<ffi.Void>);
typedef ImmersaGetSeparationProgressDart = double Function(
    ffi.Pointer<ffi.Void>);

typedef ImmersaSetStemVolumeC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32, ffi.Float);
typedef ImmersaSetStemVolumeDart = void Function(
    ffi.Pointer<ffi.Void>, int, double);

typedef ImmersaSetStemMuteC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32, ffi.Bool);
typedef ImmersaSetStemMuteDart = void Function(ffi.Pointer<ffi.Void>, int, bool);

typedef ImmersaSetStemSoloC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32, ffi.Bool);
typedef ImmersaSetStemSoloDart = void Function(ffi.Pointer<ffi.Void>, int, bool);

typedef ImmersaSetVocalOnlyC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaSetVocalOnlyDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaSetInstrumentalOnlyC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaSetInstrumentalOnlyDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaResetStemMixC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef ImmersaResetStemMixDart = void Function(ffi.Pointer<ffi.Void>);

typedef ImmersaGetStatusJsonC = ffi.Pointer<Utf8> Function(
    ffi.Pointer<ffi.Void>);
typedef ImmersaGetStatusJsonDart = ffi.Pointer<Utf8> Function(
    ffi.Pointer<ffi.Void>);

typedef ImmersaGetVisualizerJsonC = ffi.Pointer<Utf8> Function(
    ffi.Pointer<ffi.Void>);
typedef ImmersaGetVisualizerJsonDart = ffi.Pointer<Utf8> Function(
    ffi.Pointer<ffi.Void>);

typedef ImmersaGenerateTestToneC = ffi.Void Function(
    ffi.Pointer<ffi.Void>, ffi.Int32, ffi.Float, ffi.Float);
typedef ImmersaGenerateTestToneDart = void Function(
    ffi.Pointer<ffi.Void>, int, double, double);

typedef ImmersaFreeStringC = ffi.Void Function(ffi.Pointer<Utf8>);
typedef ImmersaFreeStringDart = void Function(ffi.Pointer<Utf8>);

class AudioEngineFfi {
  static AudioEngineFfi? _instance;
  ffi.DynamicLibrary? _dylib;
  ffi.Pointer<ffi.Void>? _enginePtr;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  late ImmersaEngineCreateDart _create;
  late ImmersaEngineDestroyDart _destroy;
  late ImmersaLoadFileDart _loadFile;
  late ImmersaPlayDart _play;
  late ImmersaPauseDart _pause;
  late ImmersaStopDart _stop;
  late ImmersaSeekDart _seek;
  late ImmersaSetVolumeDart _setVolume;
  late ImmersaSetHifiModeDart _setHifiMode;
  late ImmersaSetSpatialModeDart _setSpatialMode;
  late ImmersaSet8dSpeedDart _set8dSpeed;
  late ImmersaSet8dRadiusDart _set8dRadius;
  late ImmersaSet8dDirectionDart _set8dDirection;
  late ImmersaSet8dPresetDart _set8dPreset;
  late ImmersaSetEqBandDart _setEqBand;
  late ImmersaSetEqPresetDart _setEqPreset;
  late ImmersaSetBassDart _setBass;
  late ImmersaSetTrebleDart _setTreble;
  late ImmersaSetWidenerDart _setWidener;
  late ImmersaSetCompressorDart _setCompressor;
  late ImmersaSetLimiterDart _setLimiter;
  late ImmersaSetReverbDart _setReverb;
  late ImmersaSeparateStemsDart _separateStems;
  late ImmersaGetSeparationProgressDart _getSeparationProgress;
  late ImmersaSetStemVolumeDart _setStemVolume;
  late ImmersaSetStemMuteDart _setStemMute;
  late ImmersaSetStemSoloDart _setStemSolo;
  late ImmersaSetVocalOnlyDart _setVocalOnly;
  late ImmersaSetInstrumentalOnlyDart _setInstrumentalOnly;
  late ImmersaResetStemMixDart _resetStemMix;
  late ImmersaGenerateTestToneDart _generateTestTone;
  late ImmersaGetStatusJsonDart _getStatusJson;
  late ImmersaGetVisualizerJsonDart _getVisualizerJson;
  late ImmersaFreeStringDart _freeString;

  AudioEngineFfi._() {
    _initDylib();
  }

  static AudioEngineFfi get instance {
    _instance ??= AudioEngineFfi._();
    return _instance!;
  }

  void _initDylib() {
    try {
      if (Platform.isAndroid) {
        try {
          _dylib = ffi.DynamicLibrary.open('libimmersa_engine.so');
        } catch (e) {
          debugPrint('[IMMERSA] Android FFI load warning: $e');
        }
      }

      if (_dylib == null) {
        final candidates = [
          'libimmersa_engine.so',
          '../../core/audio-engine/target/release/libimmersa_engine.so',
          '../../core/audio-engine/target/debug/libimmersa_engine.so',
          '/home/mantu/Documents/PROJECTS/IMMERSA/core/audio-engine/target/release/libimmersa_engine.so',
          'libimmersa_engine.dylib',
          'immersa_engine.dll',
        ];

        for (final p in candidates) {
          if (File(p).existsSync()) {
            try {
              _dylib = ffi.DynamicLibrary.open(p);
              break;
            } catch (_) {}
          }
        }
      }

      if (_dylib == null) {
        try {
          _dylib = ffi.DynamicLibrary.open('libimmersa_engine.so');
        } catch (_) {}
      }

      if (_dylib != null) {
        _create = _dylib!
            .lookup<ffi.NativeFunction<ImmersaEngineCreateC>>(
                'immersa_engine_create')
            .asFunction();
        _destroy = _dylib!
            .lookup<ffi.NativeFunction<ImmersaEngineDestroyC>>(
                'immersa_engine_destroy')
            .asFunction();
        _loadFile = _dylib!
            .lookup<ffi.NativeFunction<ImmersaLoadFileC>>('immersa_load_file')
            .asFunction();
        _play = _dylib!
            .lookup<ffi.NativeFunction<ImmersaPlayC>>('immersa_play')
            .asFunction();
        _pause = _dylib!
            .lookup<ffi.NativeFunction<ImmersaPauseC>>('immersa_pause')
            .asFunction();
        _stop = _dylib!
            .lookup<ffi.NativeFunction<ImmersaStopC>>('immersa_stop')
            .asFunction();
        _seek = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSeekC>>('immersa_seek')
            .asFunction();
        _setVolume = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetVolumeC>>('immersa_set_volume')
            .asFunction();
        _setHifiMode = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetHifiModeC>>(
                'immersa_set_hifi_mode')
            .asFunction();
        _setSpatialMode = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetSpatialModeC>>(
                'immersa_set_spatial_mode')
            .asFunction();
        _set8dSpeed = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSet8dSpeedC>>(
                'immersa_set_8d_speed')
            .asFunction();
        _set8dRadius = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSet8dRadiusC>>(
                'immersa_set_8d_radius')
            .asFunction();
        _set8dDirection = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSet8dDirectionC>>(
                'immersa_set_8d_direction')
            .asFunction();
        _set8dPreset = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSet8dPresetC>>(
                'immersa_set_8d_preset')
            .asFunction();
        _setEqBand = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetEqBandC>>(
                'immersa_set_eq_band')
            .asFunction();
        _setEqPreset = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetEqPresetC>>(
                'immersa_set_eq_preset')
            .asFunction();
        _setBass = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetBassC>>(
                'immersa_set_bass_enhancer')
            .asFunction();
        _setTreble = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetTrebleC>>(
                'immersa_set_treble_enhancer')
            .asFunction();
        _setWidener = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetWidenerC>>(
                'immersa_set_stereo_widener')
            .asFunction();
        _setCompressor = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetCompressorC>>(
                'immersa_set_compressor')
            .asFunction();
        _setLimiter = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetLimiterC>>(
                'immersa_set_limiter')
            .asFunction();
        _setReverb = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetReverbC>>(
                'immersa_set_reverb')
            .asFunction();
        _separateStems = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSeparateStemsC>>(
                'immersa_separate_stems')
            .asFunction();
        _getSeparationProgress = _dylib!
            .lookup<ffi.NativeFunction<ImmersaGetSeparationProgressC>>(
                'immersa_get_separation_progress')
            .asFunction();
        _setStemVolume = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetStemVolumeC>>(
                'immersa_set_stem_volume')
            .asFunction();
        _setStemMute = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetStemMuteC>>(
                'immersa_set_stem_mute')
            .asFunction();
        _setStemSolo = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetStemSoloC>>(
                'immersa_set_stem_solo')
            .asFunction();
        _setVocalOnly = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetVocalOnlyC>>(
                'immersa_set_vocal_only')
            .asFunction();
        _setInstrumentalOnly = _dylib!
            .lookup<ffi.NativeFunction<ImmersaSetInstrumentalOnlyC>>(
                'immersa_set_instrumental_only')
            .asFunction();
        _resetStemMix = _dylib!
            .lookup<ffi.NativeFunction<ImmersaResetStemMixC>>(
                'immersa_reset_stem_mix')
            .asFunction();
        _generateTestTone = _dylib!
            .lookup<ffi.NativeFunction<ImmersaGenerateTestToneC>>(
                'immersa_generate_test_tone')
            .asFunction();
        _getStatusJson = _dylib!
            .lookup<ffi.NativeFunction<ImmersaGetStatusJsonC>>(
                'immersa_get_status_json')
            .asFunction();
        _getVisualizerJson = _dylib!
            .lookup<ffi.NativeFunction<ImmersaGetVisualizerJsonC>>(
                'immersa_get_visualizer_json')
            .asFunction();
        _freeString = _dylib!
            .lookup<ffi.NativeFunction<ImmersaFreeStringC>>(
                'immersa_free_string')
            .asFunction();

        _enginePtr = _create();
        _isAvailable = true;
      }
    } catch (e) {
      _isAvailable = false;
    }
  }

  TrackMetadata? loadFile(String path) {
    if (!_isAvailable || _enginePtr == null) return null;
    final pathPtr = path.toNativeUtf8();
    final resPtr = _loadFile(_enginePtr!, pathPtr);
    malloc.free(pathPtr);
    if (resPtr == ffi.nullptr) return null;

    final jsonStr = resPtr.toDartString();
    _freeString(resPtr);

    try {
      final map = jsonDecode(jsonStr);
      if (map['error'] != null) return null;
      return TrackMetadata.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  void play() {
    if (_isAvailable && _enginePtr != null) _play(_enginePtr!);
  }

  void pause() {
    if (_isAvailable && _enginePtr != null) _pause(_enginePtr!);
  }

  void stop() {
    if (_isAvailable && _enginePtr != null) _stop(_enginePtr!);
  }

  void seek(double seconds) {
    if (_isAvailable && _enginePtr != null) _seek(_enginePtr!, seconds);
  }

  void setVolume(double volume) {
    if (_isAvailable && _enginePtr != null) _setVolume(_enginePtr!, volume);
  }

  void setHifiMode(bool enabled) {
    if (_isAvailable && _enginePtr != null) _setHifiMode(_enginePtr!, enabled);
  }

  void setSpatialMode(int modeIdx) {
    if (_isAvailable && _enginePtr != null) {
      _setSpatialMode(_enginePtr!, modeIdx);
    }
  }

  void set8dSpeed(double speedHz) {
    if (_isAvailable && _enginePtr != null) _set8dSpeed(_enginePtr!, speedHz);
  }

  void set8dRadius(double radiusM) {
    if (_isAvailable && _enginePtr != null) _set8dRadius(_enginePtr!, radiusM);
  }

  void set8dDirection(bool clockwise) {
    if (_isAvailable && _enginePtr != null) {
      _set8dDirection(_enginePtr!, clockwise);
    }
  }

  void set8dPreset(int presetIdx) {
    if (_isAvailable && _enginePtr != null) {
      _set8dPreset(_enginePtr!, presetIdx);
    }
  }

  void setEqBand(int bandIndex, double gainDb) {
    if (_isAvailable && _enginePtr != null) {
      _setEqBand(_enginePtr!, bandIndex, gainDb);
    }
  }

  void setEqPreset(int presetIdx) {
    if (_isAvailable && _enginePtr != null) {
      _setEqPreset(_enginePtr!, presetIdx);
    }
  }

  void setBassEnhancer(bool enabled, double amount) {
    if (_isAvailable && _enginePtr != null) {
      _setBass(_enginePtr!, enabled, amount);
    }
  }

  void setTrebleEnhancer(bool enabled, double amount) {
    if (_isAvailable && _enginePtr != null) {
      _setTreble(_enginePtr!, enabled, amount);
    }
  }

  void setStereoWidener(bool enabled, double width) {
    if (_isAvailable && _enginePtr != null) {
      _setWidener(_enginePtr!, enabled, width);
    }
  }

  void setCompressor(bool enabled, double thresholdDb, double ratio) {
    if (_isAvailable && _enginePtr != null) {
      _setCompressor(_enginePtr!, enabled, thresholdDb, ratio);
    }
  }

  void setLimiter(bool enabled, double ceilingDb) {
    if (_isAvailable && _enginePtr != null) {
      _setLimiter(_enginePtr!, enabled, ceilingDb);
    }
  }

  void setReverb(bool enabled, double roomSize, double wet) {
    if (_isAvailable && _enginePtr != null) {
      _setReverb(_enginePtr!, enabled, roomSize, wet);
    }
  }

  bool separateStems() {
    if (_isAvailable && _enginePtr != null) {
      return _separateStems(_enginePtr!);
    }
    return false;
  }

  double getSeparationProgress() {
    if (_isAvailable && _enginePtr != null) {
      return _getSeparationProgress(_enginePtr!);
    }
    return 0.0;
  }

  void setStemVolume(int stemIdx, double volume) {
    if (_isAvailable && _enginePtr != null) {
      _setStemVolume(_enginePtr!, stemIdx, volume);
    }
  }

  void setStemMute(int stemIdx, bool muted) {
    if (_isAvailable && _enginePtr != null) {
      _setStemMute(_enginePtr!, stemIdx, muted);
    }
  }

  void setStemSolo(int stemIdx, bool solo) {
    if (_isAvailable && _enginePtr != null) {
      _setStemSolo(_enginePtr!, stemIdx, solo);
    }
  }

  void setVocalOnly() {
    if (_isAvailable && _enginePtr != null) _setVocalOnly(_enginePtr!);
  }

  void setInstrumentalOnly() {
    if (_isAvailable && _enginePtr != null) _setInstrumentalOnly(_enginePtr!);
  }

  void resetStemMix() {
    if (_isAvailable && _enginePtr != null) _resetStemMix(_enginePtr!);
  }

  void generateTestTone(int toneType, double frequencyHz, double durationSec) {
    if (_isAvailable && _enginePtr != null) {
      _generateTestTone(_enginePtr!, toneType, frequencyHz, durationSec);
    }
  }

  Map<String, dynamic>? getStatus() {
    if (!_isAvailable || _enginePtr == null) return null;
    final resPtr = _getStatusJson(_enginePtr!);
    if (resPtr == ffi.nullptr) return null;

    final jsonStr = resPtr.toDartString();
    _freeString(resPtr);

    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  VisualizerModel getVisualizerData() {
    if (!_isAvailable || _enginePtr == null) {
      return VisualizerModel.empty();
    }
    final resPtr = _getVisualizerJson(_enginePtr!);
    if (resPtr == ffi.nullptr) return VisualizerModel.empty();

    final jsonStr = resPtr.toDartString();
    _freeString(resPtr);

    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return VisualizerModel.fromJson(map);
    } catch (_) {
      return VisualizerModel.empty();
    }
  }

  void dispose() {
    if (_isAvailable && _enginePtr != null) {
      _destroy(_enginePtr!);
      _enginePtr = null;
    }
  }
}
