# IMMERSA — Complete Multi-Platform Build Manual 🛠️

This manual provides detailed instructions for building IMMERSA on all supported target platforms: **Android**, **Linux Desktop**, **Windows**, **macOS**, **iOS**, and **Web**.

---

## 📋 Table of Contents
1. [Prerequisites](#prerequisites)
2. [Android Build Guide](#1-android-apk--app-bundle)
3. [Linux Desktop Build Guide](#2-linux-desktop-app)
4. [Windows Build Guide](#3-windows-desktop-app)
5. [macOS & iOS Build Guide](#4-macos--ios-build-guide)
6. [Automated Testing & CI/CD](#5-automated-testing)

---

## 🧰 Prerequisites

Install the following standard developer toolchains:

| Tool | Minimum Version | Description |
|------|----------------|-------------|
| **Flutter SDK** | `3.22.0+` | UI Framework & cross-platform runner |
| **Rust Toolchain** | `1.78.0+` | Native Audio DSP Core & C-FFI |
| **Android NDK** | `r26+` | C/C++ & Rust Android cross-compilation |
| **CMake & Clang** | `3.20+` | C/C++ building & linking |

Verify your environment:
```bash
flutter doctor -v
rustc --version
cargo --version
```

---

## 1. Android (APK & App Bundle)

### Target Architectures
- `arm64-v8a` (`aarch64-linux-android`) — 64-bit ARM (Standard modern phones)
- `armeabi-v7a` (`armv7-linux-androideabi`) — 32-bit ARM (Legacy phones)
- `x86_64` (`x86_64-linux-android`) — 64-bit x86 (Android Emulators / Chromebooks)

### Step 1: Add Rust Targets
```bash
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
```

### Step 2: Set Android NDK Toolchain Environment
```bash
# Update this path to match your local Android SDK / NDK location:
export ANDROID_NDK_HOME="$HOME/Android/Sdk/ndk/28.2.13676358"
export NDK_BIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
export PATH="$NDK_BIN:$PATH"

# ARM64 Linker
export CC_aarch64_linux_android="$NDK_BIN/aarch64-linux-android24-clang"
export CXX_aarch64_linux_android="$NDK_BIN/aarch64-linux-android24-clang++"
export AR_aarch64_linux_android="$NDK_BIN/llvm-ar"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$NDK_BIN/aarch64-linux-android24-clang"

# ARMv7 Linker
export CC_armv7_linux_androideabi="$NDK_BIN/armv7a-linux-androideabi24-clang"
export CXX_armv7_linux_androideabi="$NDK_BIN/armv7a-linux-androideabi24-clang++"
export AR_armv7_linux_androideabi="$NDK_BIN/llvm-ar"
export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$NDK_BIN/armv7a-linux-androideabi24-clang"

# x86_64 Linker
export CC_x86_64_linux_android="$NDK_BIN/x86_64-linux-android24-clang"
export CXX_x86_64_linux_android="$NDK_BIN/x86_64-linux-android24-clang++"
export AR_x86_64_linux_android="$NDK_BIN/llvm-ar"
export CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER="$NDK_BIN/x86_64-linux-android24-clang"
```

### Step 3: Compile Rust Native Shared Libraries
```bash
cd core/audio-engine
cargo build --release --target aarch64-linux-android
cargo build --release --target armv7-linux-androideabi
cargo build --release --target x86_64-linux-android

# Place compiled .so binaries in Flutter Android jniLibs
mkdir -p ../../apps/immersa_app/android/app/src/main/jniLibs/arm64-v8a
mkdir -p ../../apps/immersa_app/android/app/src/main/jniLibs/armeabi-v7a
mkdir -p ../../apps/immersa_app/android/app/src/main/jniLibs/x86_64

cp target/aarch64-linux-android/release/libimmersa_engine.so ../../apps/immersa_app/android/app/src/main/jniLibs/arm64-v8a/
cp target/armv7-linux-androideabi/release/libimmersa_engine.so ../../apps/immersa_app/android/app/src/main/jniLibs/armeabi-v7a/
cp target/x86_64-linux-android/release/libimmersa_engine.so ../../apps/immersa_app/android/app/src/main/jniLibs/x86_64/
```

### Step 4: Build Flutter Android APK / App Bundle
```bash
cd ../../apps/immersa_app
flutter pub get

# Production Release APK (FAT / Universal APK)
flutter build apk --release

# Split Per-ABI APKs (Smaller file size per architecture)
flutter build apk --release --split-per-abi

# Google Play Store App Bundle (AAB)
flutter build appbundle --release
```

---

## 2. Linux Desktop App

### Dependencies
```bash
# Ubuntu / Debian / Linux Mint:
sudo apt update
sudo apt install libasound2-dev libpulse-dev clang cmake pkg-config build-essential

# Fedora / RedHat:
sudo dnf install alsa-lib-devel pulseaudio-libs-devel clang cmake pkgconf-pkg-config

# Arch Linux:
sudo pacman -S alsa-lib libpulse clang cmake pkgconf base-devel
```

### Build Instructions:
```bash
# 1. Build Rust DSP Core
cd core/audio-engine
cargo build --release

# 2. Build Flutter Linux Bundle
cd ../../apps/immersa_app
flutter pub get
flutter build linux --release
```
The executable bundle is located at: `apps/immersa_app/build/linux/x64/release/bundle/immersa_app`.

---

## 3. Windows Desktop App

### Prerequisites
- Visual Studio 2022 (Community or higher) with **Desktop development with C++** selected.
- MSVC Rust target: `rustup target add x86_64-pc-windows-msvc`.

### Build Instructions (PowerShell):
```powershell
# 1. Build Rust DSP Core
cd core\audio-engine
cargo build --release --target x86_64-pc-windows-msvc

# 2. Copy DLL
Copy-Item "target\x86_64-pc-windows-msvc\release\immersa_engine.dll" -Destination "..\..\apps\immersa_app\windows\"

# 3. Build Flutter Windows
cd ..\..\apps\immersa_app
flutter pub get
flutter build windows --release
```
Executable output: `apps/immersa_app/build/windows/x64/runner/Release/immersa_app.exe`.

---

## 4. macOS & iOS Build Guide

### macOS Universal Binary (Apple Silicon + Intel):
```bash
# 1. Add Apple Targets
rustup target add aarch64-apple-darwin x86_64-apple-darwin

# 2. Build both architectures
cd core/audio-engine
cargo build --release --target aarch64-apple-darwin
cargo build --release --target x86_64-apple-darwin

# 3. Create Universal dylib with lipo
mkdir -p ../../apps/immersa_app/macos/Frameworks
lipo -create -output ../../apps/immersa_app/macos/Frameworks/libimmersa_engine.dylib \
  target/aarch64-apple-darwin/release/libimmersa_engine.dylib \
  target/x86_64-apple-darwin/release/libimmersa_engine.dylib

# 4. Build Flutter App
cd ../../apps/immersa_app
flutter pub get
flutter build macos --release
```

---

## 5. Automated Testing

### Test Native Rust DSP Core:
```bash
cd core/audio-engine
cargo test
```

### Test Flutter UI & Services:
```bash
cd apps/immersa_app
flutter test
flutter analyze
```
