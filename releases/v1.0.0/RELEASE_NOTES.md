# IMMERSA v1.0.0 — Production Release 🚀

**Release Date**: August 25, 2026  
**Build Number**: `1.0.0+1`  
**License**: MIT  

---

## 🎧 What's New in Version 1.0.0

IMMERSA v1.0.0 is the first production release of the next-generation cross-platform spatial audio & AI stem music player.

### ✨ Core Features & Highlights

1. **🎛️ Precision 10-Band Graphic Equalizer**:
   - 10 peaking biquad filters spanning 31.25Hz to 16kHz.
   - 1-Tap Genre presets (*Rock, Pop, EDM, Hip-Hop, Cinema, Classical, Bass Boost, Flat*).
   - Logarithmic hardware frequency mapping on Android & desktop DACs.

2. **🌌 8D Dynamic Spatial Audio Orbit**:
   - Continuous 360° binaural head-rotation with Woodworth Interaural Time Difference (ITD) & ILD head-shadow filtering.
   - Smooth 40 FPS native hardware orbit physics with customizable radius and speed.

3. **🎤 Instant AI Vocal Isolation & Karaoke Mode**:
   - **🎤 Karaoke (Remove Vocals)**: Instant center-channel vocal notch filter (-15dB at 300Hz–3.5kHz) with sub-bass and air-treble boost.
   - **🗣️ Vocal Only (Acapella)**: Lead vocal presence boost (+14dB) with bass and cymbal attenuation.
   - **🎚️ 4-Stem Fader Mixer**: Live level adjustments, solo, and mute for Vocals, Drums, Bass, and Other Instruments.

4. **🔊 Acoustic Boosters & Dynamics**:
   - Psychoacoustic Sub-Bass Enhancer & High-Air Treble Exciter.
   - Mid-Side Stereo Widener (up to 250% soundstage expansion).
   - Studio Dynamic Range Compressor & Soft-Clipping Master Limiter.

5. **📊 120 FPS Fluid Harmonic Visualizer**:
   - 64-band real-time FFT spectrum visualizer with spring-damping physics and falling peak caps.
   - Multi-layer Bézier fluid waveforms.
   - 360° Orbital Radar with comet particle tail.

6. **🛠️ Audio Diagnostics & Hardware Test Bench**:
   - Telemetry HUD with sample rate, channels, buffer latency, and output device monitoring.
   - Pure synthetic hardware test signal generators (80Hz Bass, 1kHz Vocal, 8kHz Treble, Stereo Sweep, Chord, Overdrive +6dB).

---

## 📦 Release Artifacts & Checksums

| Package / Artifact | Target Architecture | Size | Description |
|--------------------|---------------------|------|-------------|
| `IMMERSA-v1.0.0-universal.apk` | Universal (All ABIs) | 60 MB | Fat APK containing ARM64, ARMv7, and x86_64 binaries |
| `IMMERSA-v1.0.0-arm64-v8a.apk` | ARM64 (`aarch64`) | 21 MB | Optimized for modern Android smartphones & tablets |
| `IMMERSA-v1.0.0-armeabi-v7a.apk` | ARMv7 (`armv7a`) | 18 MB | Optimized for 32-bit Android legacy devices |
| `IMMERSA-v1.0.0-x86_64.apk` | x86_64 | 23 MB | Optimized for Android Emulators & ChromeOS |
| `IMMERSA-v1.0.0-release.aab` | Google Play Bundle | 59 MB | Production Android App Bundle for Play Store distribution |

### SHA256 Verification:
```
See SHA256SUMS.txt
```

---

## 📥 Installation

```bash
# Universal APK:
adb install -r releases/v1.0.0/IMMERSA-v1.0.0-universal.apk

# Modern 64-bit Android Phones (Recommended):
adb install -r releases/v1.0.0/IMMERSA-v1.0.0-arm64-v8a.apk
```
