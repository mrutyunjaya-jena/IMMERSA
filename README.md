# IMMERSA 🎧✨

> **Next-Generation Cross-Platform Hi-Fi Music Player & Real-Time DSP Audio Engine**  
> *10-Band Equalizer • 8D Spatial Dynamic Orbit • AI Stem Isolation & Karaoke • Binaural HRTF • Lock-Free Rust DSP*

---

## 🌟 Overview

**IMMERSA** is an advanced, cross-platform audio player and real-time digital signal processing (DSP) suite engineered for audiophiles, music producers, and everyday listeners. Powered by a high-performance **Rust native DSP core** and a modern **Flutter adaptive user interface**, IMMERSA delivers true hardware-level audio modulation, zero-latency vocal removal/isolation, and dynamic 360° orbital spatialization.

```
INPUT AUDIO FILE (MP3 / FLAC / WAV / AAC / M4A / OGG)
                     ↓
        Symphonia Decoder & Resampler
                     ↓
       PCM Stereo Normalization (f32)
                     ↓
     AI Source Separation / Live Mid-Side Gating
    (Vocals / Drums / Bass / Other / Karaoke)
                     ↓
             10-Band Graphic EQ
      (31Hz to 16kHz Peaking Biquad Filters)
                     ↓
     Harmonic Bass & Treble Air Enhancers
                     ↓
      Mid-Side Stereo Widener Matrix
                     ↓
        Dynamic Range Compressor
                     ↓
   HRTF Binaural 3D & 8D Orbit Spatializer
 (Woodworth ITD + ILD Head Shadow + Pinna Filter)
                     ↓
              Schroeder Reverb
                     ↓
      Master Soft-Clipping Peak Limiter
                     ↓
           Live Visualizer Ring Buffer
                     ↓
  Audio Hardware Output Device (cpal / oboe / AudioTrack)
```

---

## 🚀 Key Features

### 1. 🎛️ Precision 10-Band Graphic Equalizer
- 10 independent biquad peaking filters: `31.25Hz`, `62.5Hz`, `125Hz`, `250Hz`, `500Hz`, `1kHz`, `2kHz`, `4kHz`, `8kHz`, `16kHz`.
- 1-Tap Genre Presets: *Flat, Bass Boost, Vocal, Rock, Pop, EDM, Hip-Hop, Cinema, Classical, Audiophile*.
- Dynamic logarithmic frequency mapping for all mobile and desktop hardware DACs.

### 2. 🌌 8D Audio & 360° Dynamic Spatial Orbit
- Continuous orbital movement around the listener's head at 60 FPS / 40 FPS native hardware rate.
- Woodworth Interaural Time Difference (**ITD**) & Interaural Level Difference (**ILD**) head-shadow filtering.
- Customizable orbit radius, revolution speed (Hz), depth, and directional rotation (Clockwise / Counter-Clockwise).

### 3. 🎤 AI Stem Separation & Zero-Latency Karaoke
- **🎤 Instant Karaoke Mode**: Real-time center-channel vocal phase cancellation (-15dB at 300Hz–3.5kHz) with sub-bass and high-air compensation to instantly strip lead vocals.
- **🗣️ Vocal Only (Acapella)**: Isolates lead speech presence (+14dB) while suppressing side backing instruments and bass rumble.
- **🎚️ 4-Stem Fader Console**: Independent live volume sliders, mute, and solo controls for **Vocals, Drums, Bass, and Other Instruments**.
- **🧠 Spectral STFT AI Engine**: Offline Short-Time Fourier Transform source separation with Hann windowing and spectral phase masking.

### 4. 🔊 Acoustic Enhancers & Dynamics
- **Psychoacoustic Bass Enhancer**: Low-shelf sub-bass harmonic reinforcement.
- **Treble Air Exciter**: High-shelf harmonic exciter for crystal-clear vocals and crisp cymbals.
- **Mid-Side Stereo Widener**: Expands soundstage width up to 250% without phase distortion.
- **Dynamic Compressor**: Studio-grade threshold, ratio, attack, and release compression.
- **Master Peak Limiter**: Soft-clipping saturation preventing digital clipping distortion.

### 5. 📊 120 FPS Fluid Harmonic Visualizer
- 64-band real-time FFT spectrum visualizer with spring-damping physics and falling peak caps.
- Multi-layer Bézier fluid waveforms.
- 360° Orbital Radar with 6-particle comet trajectory tail.

### 6. 🛠️ Audio Diagnostics & Hardware DSP Test Bench
- Real-time telemetry HUD displaying active sample rate, channels, buffer latency, output device, and active DSP modules.
- Built-in synthetic test signal generators:
  - `80 Hz Sub-Bass Sine Wave`
  - `1000 Hz Mid Vocal Sine Wave`
  - `8000 Hz Treble Air Sine Wave`
  - `Stereo Sweep Tone (Left → Right)`
  - `3-Tone Harmonic Chord (80Hz + 1kHz + 8kHz)`
  - `+6 dB Overdrive Soft-Clipping Limiter Test`

---

## 📁 Repository Structure

```
IMMERSA/
├── core/
│   └── audio-engine/            # High-Performance Rust DSP Audio Engine
│       ├── Cargo.toml
│       └── src/
│           ├── lib.rs           # Engine entry point & automated test suite
│           ├── engine.rs        # Master audio pipeline & stream rendering
│           ├── ffi.rs           # C-ABI Foreign Function Interface for Flutter
│           ├── decoder/         # Symphonia media decoders & resamplers
│           ├── dsp/             # 10-Band EQ, Bass/Treble, Compressor, Limiter
│           ├── spatial/         # HRTF binaural spatializer & 8D orbit engine
│           ├── stems/           # AI STFT source separator & stem mixer
│           └── visualizer/      # Ring-buffer audio visualizer stream
├── apps/
│   └── immersa_app/             # Flutter Adaptive Cross-Platform Application
│       ├── pubspec.yaml
│       ├── android/             # Android Kotlin AudioFX bridge & Native Manifest
│       ├── lib/
│       │   ├── main.dart
│       │   ├── models/          # DSP, Spatial, Stem, Visualizer, Track models
│       │   ├── services/        # AudioPlayerService, AudioEngineFFI, AudioFX
│       │   ├── screens/         # NowPlaying, AudioLab, Spatial8D, AIStudio, Diagnostics
│       │   ├── theme/           # Immersa Neon Glassmorphic Theme System
│       │   └── widgets/         # SpectrumVisualizer, OrbitRadar, GlassCard
│       └── test/                # Flutter unit and widget tests
├── README.md                    # Project documentation
├── BUILD.md                     # Comprehensive multi-platform build manual
└── .gitignore
```

---

## 🛠️ Multi-Platform Build Manual

### Prerequisites
- **Flutter SDK**: `>= 3.22.0` ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Rust Toolchain**: `>= 1.78.0` (`rustup default stable`)
- **Android NDK**: `r26` or newer (for Android builds)

---

### 📱 1. Android (APK & App Bundle)

#### Step 1: Install Rust Android Targets
```bash
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
```

#### Step 2: Cross-Compile Rust Shared Libraries
Set your Android NDK path (example below for Linux/macOS):
```bash
export ANDROID_NDK_HOME="$HOME/Android/Sdk/ndk/28.2.13676358"
export NDK_BIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
export PATH="$NDK_BIN:$PATH"

export CC_aarch64_linux_android="$NDK_BIN/aarch64-linux-android24-clang"
export CXX_aarch64_linux_android="$NDK_BIN/aarch64-linux-android24-clang++"
export AR_aarch64_linux_android="$NDK_BIN/llvm-ar"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$NDK_BIN/aarch64-linux-android24-clang"

export CC_armv7_linux_androideabi="$NDK_BIN/armv7a-linux-androideabi24-clang"
export CXX_armv7_linux_androideabi="$NDK_BIN/armv7a-linux-androideabi24-clang++"
export AR_armv7_linux_androideabi="$NDK_BIN/llvm-ar"
export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$NDK_BIN/armv7a-linux-androideabi24-clang"

export CC_x86_64_linux_android="$NDK_BIN/x86_64-linux-android24-clang"
export CXX_x86_64_linux_android="$NDK_BIN/x86_64-linux-android24-clang++"
export AR_x86_64_linux_android="$NDK_BIN/llvm-ar"
export CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER="$NDK_BIN/x86_64-linux-android24-clang"

cd core/audio-engine
cargo build --release --target aarch64-linux-android
cargo build --release --target armv7-linux-androideabi
cargo build --release --target x86_64-linux-android

# Copy compiled .so binaries to Flutter jniLibs
mkdir -p ../../apps/immersa_app/android/app/src/main/jniLibs/{arm64-v8a,armeabi-v7a,x86_64}
cp target/aarch64-linux-android/release/libimmersa_engine.so ../../apps/immersa_app/android/app/src/main/jniLibs/arm64-v8a/
cp target/armv7-linux-androideabi/release/libimmersa_engine.so ../../apps/immersa_app/android/app/src/main/jniLibs/armeabi-v7a/
cp target/x86_64-linux-android/release/libimmersa_engine.so ../../apps/immersa_app/android/app/src/main/jniLibs/x86_64/
```

#### Step 3: Build Android Release APK
```bash
cd apps/immersa_app
flutter pub get
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

---

### 🐧 2. Linux Desktop

#### Prerequisites (Debian/Ubuntu/Fedora/Arch)
```bash
# Ubuntu/Debian:
sudo apt install libasound2-dev libpulse-dev clang pkg-config

# Fedora/RHEL:
sudo dnf install alsa-lib-devel pulseaudio-libs-devel clang pkg-config

# Arch Linux:
sudo pacman -S alsa-lib libpulse clang pkgconf
```

#### Build:
```bash
cd core/audio-engine
cargo build --release

cd ../../apps/immersa_app
flutter pub get
flutter build linux --release
```
Output: `build/linux/x64/release/bundle/`

---

### 🪟 3. Windows (x86_64)

#### Prerequisites
- Visual Studio 2022 with Desktop development with C++
- Rust `x86_64-pc-windows-msvc`

#### Build:
```powershell
cd core/audio-engine
cargo build --release --target x86_64-pc-windows-msvc

cd ../../apps/immersa_app
flutter pub get
flutter build windows --release
```
Output: `build/windows/x64/runner/Release/`

---

### 🍎 4. macOS / iOS

#### Build for macOS:
```bash
cd core/audio-engine
cargo build --release --target aarch64-apple-darwin
cargo build --release --target x86_64-apple-darwin

cd ../../apps/immersa_app
flutter pub get
flutter build macos --release
```

#### Build for iOS:
```bash
cd core/audio-engine
cargo build --release --target aarch64-apple-ios
cargo build --release --target aarch64-apple-ios-sim

cd ../../apps/immersa_app
flutter pub get
flutter build ipa --release
```

---

## 🧪 Testing & Quality Assurance

### Run Core Rust DSP Automated Test Suite:
```bash
cd core/audio-engine
cargo test
```
*All 11 automated DSP tests (10-Band EQ, Biquad response, 8D Orbit, Limiter, HRTF, Real-time Vocal/Karaoke cancellation, Bit-Perfect Bypass) run in < 0.05s.*

### Run Flutter Unit & Widget Tests:
```bash
cd apps/immersa_app
flutter test
flutter analyze
```

---

## 📜 License

IMMERSA is distributed under the MIT License. See [LICENSE](LICENSE) for details.
