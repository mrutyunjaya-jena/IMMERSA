import 'dart:convert';
import 'dart:typed_data';

class TrackMetadata {
  final String filePath;
  final String title;
  final String artist;
  final String album;
  final String genre;
  final int? year;
  final double durationSeconds;
  final int sampleRate;
  final int channels;
  final int? bitDepth;
  final String formatName;
  final bool hasArtwork;
  final String? artworkMime;
  final String? artworkBase64;
  final Uint8List? _rawArtworkBytes;

  TrackMetadata({
    required this.filePath,
    required this.title,
    required this.artist,
    required this.album,
    required this.genre,
    this.year,
    required this.durationSeconds,
    required this.sampleRate,
    required this.channels,
    this.bitDepth,
    required this.formatName,
    required this.hasArtwork,
    this.artworkMime,
    this.artworkBase64,
    Uint8List? artworkBytes,
  }) : _rawArtworkBytes = artworkBytes;

  Uint8List? get artworkBytes {
    if (_rawArtworkBytes != null) return _rawArtworkBytes;
    if (artworkBase64 != null && artworkBase64!.isNotEmpty) {
      try {
        return base64Decode(artworkBase64!);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String get durationFormatted {
    final minutes = durationSeconds ~/ 60;
    final seconds = (durationSeconds % 60).toInt();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String get audioQualityBadge {
    final khz = (sampleRate / 1000.0).toStringAsFixed(1);
    final bits = bitDepth != null ? '$bitDepth-bit' : '16-bit';
    return '$formatName • $khz kHz • $bits';
  }

  factory TrackMetadata.fromJson(Map<String, dynamic> json) {
    return TrackMetadata(
      filePath: json['file_path'] as String? ?? '',
      title: json['title'] as String? ?? 'Unknown Title',
      artist: json['artist'] as String? ?? 'Unknown Artist',
      album: json['album'] as String? ?? 'Unknown Album',
      genre: json['genre'] as String? ?? 'Audio',
      year: json['year'] as int?,
      durationSeconds: (json['duration_seconds'] as num?)?.toDouble() ?? 0.0,
      sampleRate: json['sample_rate'] as int? ?? 44100,
      channels: json['channels'] as int? ?? 2,
      bitDepth: json['bit_depth'] as int?,
      formatName: json['format_name'] as String? ?? 'AUDIO',
      hasArtwork: json['has_artwork'] as bool? ?? false,
      artworkMime: json['artwork_mime'] as String?,
      artworkBase64: json['artwork_base64'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'file_path': filePath,
      'title': title,
      'artist': artist,
      'album': album,
      'genre': genre,
      'year': year,
      'duration_seconds': durationSeconds,
      'sample_rate': sampleRate,
      'channels': channels,
      'bit_depth': bitDepth,
      'format_name': formatName,
      'has_artwork': hasArtwork,
      'artwork_mime': artworkMime,
      'artwork_base64': artworkBase64,
    };
  }
}
