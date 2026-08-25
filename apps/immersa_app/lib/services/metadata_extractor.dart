import 'dart:io';
import 'package:flutter/foundation.dart';

class AudioArtworkExtractor {
  /// Extract embedded album artwork (JPEG/PNG bytes) from MP3 (ID3v2 APIC), FLAC (PICTURE), or M4A (covr)
  static Future<Uint8List?> extractArtwork(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;

      final length = await file.length();
      if (length < 128) return null;

      // Read initial header chunk (up to 512KB for embedded image frames)
      final readSize = length > 524288 ? 524288 : length;
      final raf = await file.open(mode: FileMode.read);
      final bytes = await raf.read(readSize);
      await raf.close();

      // 1. Check ID3v2 (MP3)
      if (bytes.length >= 10 &&
          bytes[0] == 0x49 && // 'I'
          bytes[1] == 0x44 && // 'D'
          bytes[2] == 0x33) { // '3'
        final artwork = _parseId3v2Artwork(bytes);
        if (artwork != null) return artwork;
      }

      // 2. Check FLAC (fLaC)
      if (bytes.length >= 4 &&
          bytes[0] == 0x66 && // 'f'
          bytes[1] == 0x4C && // 'L'
          bytes[2] == 0x61 && // 'a'
          bytes[3] == 0x43) { // 'C'
        final artwork = _parseFlacArtwork(bytes);
        if (artwork != null) return artwork;
      }

      // 3. Fallback signature search for embedded JPEG / PNG image anywhere in the header chunk
      return _findEmbeddedImage(bytes);
    } catch (e) {
      debugPrint('[IMMERSA] Artwork extraction warning: $e');
      return null;
    }
  }

  static Uint8List? _parseId3v2Artwork(Uint8List bytes) {
    try {
      // Find 'APIC' frame in ID3v2
      for (int i = 10; i < bytes.length - 10; i++) {
        if (bytes[i] == 0x41 && // 'A'
            bytes[i + 1] == 0x50 && // 'P'
            bytes[i + 2] == 0x49 && // 'I'
            bytes[i + 3] == 0x43) { // 'C'
          // APIC found, search forward for JPEG (FF D8 FF) or PNG (89 50 4E 47)
          final searchStart = i + 10;
          final searchEnd = (searchStart + 200).clamp(0, bytes.length - 4);
          for (int j = searchStart; j < searchEnd; j++) {
            // JPEG magic bytes: 0xFF, 0xD8, 0xFF
            if (bytes[j] == 0xFF && bytes[j + 1] == 0xD8 && bytes[j + 2] == 0xFF) {
              return _extractJpegFrom(bytes, j);
            }
            // PNG magic bytes: 0x89, 0x50, 0x4E, 0x47
            if (bytes[j] == 0x89 && bytes[j + 1] == 0x50 && bytes[j + 2] == 0x4E && bytes[j + 3] == 0x47) {
              return _extractPngFrom(bytes, j);
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  static Uint8List? _parseFlacArtwork(Uint8List bytes) {
    try {
      // Search for PICTURE metadata block
      for (int i = 4; i < bytes.length - 8; i++) {
        if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8 && bytes[i + 2] == 0xFF) {
          return _extractJpegFrom(bytes, i);
        }
        if (bytes[i] == 0x89 && bytes[i + 1] == 0x50 && bytes[i + 2] == 0x4E && bytes[i + 3] == 0x47) {
          return _extractPngFrom(bytes, i);
        }
      }
    } catch (_) {}
    return null;
  }

  static Uint8List? _findEmbeddedImage(Uint8List bytes) {
    for (int i = 0; i < bytes.length - 4; i++) {
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8 && bytes[i + 2] == 0xFF) {
        return _extractJpegFrom(bytes, i);
      }
      if (bytes[i] == 0x89 && bytes[i + 1] == 0x50 && bytes[i + 2] == 0x4E && bytes[i + 3] == 0x47) {
        return _extractPngFrom(bytes, i);
      }
    }
    return null;
  }

  static Uint8List? _extractJpegFrom(Uint8List bytes, int startIndex) {
    // Find JPEG End-Of-Image marker (FF D9)
    for (int i = startIndex + 10; i < bytes.length - 1; i++) {
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD9) {
        return bytes.sublist(startIndex, i + 2);
      }
    }
    // If EOI marker not within the chunk, return sublist up to available boundary
    return bytes.sublist(startIndex);
  }

  static Uint8List? _extractPngFrom(Uint8List bytes, int startIndex) {
    // Find PNG IEND chunk
    for (int i = startIndex + 8; i < bytes.length - 8; i++) {
      if (bytes[i] == 0x49 && bytes[i + 1] == 0x45 && bytes[i + 2] == 0x4E && bytes[i + 3] == 0x44) {
        return bytes.sublist(startIndex, (i + 8).clamp(0, bytes.length));
      }
    }
    return bytes.sublist(startIndex);
  }
}
