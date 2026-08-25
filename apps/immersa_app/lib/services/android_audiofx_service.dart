import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AndroidAudioFxService {
  static const MethodChannel _channel = MethodChannel('com.immersa.audio/dsp');
  static final AndroidAudioFxService instance = AndroidAudioFxService._();

  AndroidAudioFxService._() {
    init();
  }

  Future<void> init() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('init');
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX init error: $e');
    }
  }

  // --- Playback Controls ---
  Future<bool> playFile(String path) async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('playFile', {'path': path});
      return res ?? false;
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX playFile error: $e');
      return false;
    }
  }

  Future<void> resume() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('resume');
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX resume error: $e');
    }
  }

  Future<void> pause() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('pause');
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX pause error: $e');
    }
  }

  Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('stop');
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX stop error: $e');
    }
  }

  Future<void> seek(int positionMs) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('seek', {'positionMs': positionMs});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX seek error: $e');
    }
  }

  Future<void> setVolume(double volume) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setVolume', {'volume': volume});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setVolume error: $e');
    }
  }

  Future<int> getPosition() async {
    if (!Platform.isAndroid) return 0;
    try {
      final pos = await _channel.invokeMethod<int>('getPosition');
      return pos ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<int> getDuration() async {
    if (!Platform.isAndroid) return 0;
    try {
      final dur = await _channel.invokeMethod<int>('getDuration');
      return dur ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<bool> isPlaying() async {
    if (!Platform.isAndroid) return false;
    try {
      final playing = await _channel.invokeMethod<bool>('isPlaying');
      return playing ?? false;
    } catch (_) {
      return false;
    }
  }

  // --- DSP & AudioFX Controls ---
  Future<void> setEqBand(int band, double gainDb) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setEqBand', {'band': band, 'gainDb': gainDb});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setEqBand error: $e');
    }
  }

  Future<void> setEqGains(List<double> gains) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setEqGains', {'gains': gains});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setEqGains error: $e');
    }
  }

  Future<void> setBassBoost(bool enabled, double strength) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setBassBoost', {'enabled': enabled, 'strength': strength});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setBassBoost error: $e');
    }
  }

  Future<void> setVirtualizer(bool enabled, double strength) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setVirtualizer', {'enabled': enabled, 'strength': strength});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setVirtualizer error: $e');
    }
  }

  Future<void> setKaraoke(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setKaraoke', {'enabled': enabled});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setKaraoke error: $e');
    }
  }

  Future<void> setVocalOnly(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setVocalOnly', {'enabled': enabled});
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setVocalOnly error: $e');
    }
  }

  Future<void> setStemGains(double vocal, double bass, double drums, double inst) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setStemGains', {
        'vocal': vocal,
        'bass': bass,
        'drums': drums,
        'inst': inst,
      });
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX setStemGains error: $e');
    }
  }

  Future<void> set8dParams(bool enabled, double speed, double radius, bool clockwise) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('set8dParams', {
        'enabled': enabled,
        'speed': speed,
        'radius': radius,
        'clockwise': clockwise,
      });
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX set8dParams error: $e');
    }
  }

  Future<void> resetEq() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('resetEq');
    } catch (e) {
      debugPrint('[IMMERSA] AudioFX resetEq error: $e');
    }
  }
}
