import 'track_metadata.dart';

class Playlist {
  final String id;
  String name;
  String description;
  final DateTime createdAt;
  final List<TrackMetadata> tracks;

  Playlist({
    required this.id,
    required this.name,
    this.description = '',
    DateTime? createdAt,
    List<TrackMetadata>? tracks,
  })  : createdAt = createdAt ?? DateTime.now(),
        tracks = tracks ?? [];

  int get trackCount => tracks.length;

  double get totalDurationSeconds =>
      tracks.fold(0.0, (sum, t) => sum + t.durationSeconds);

  String get totalDurationFormatted {
    final minutes = (totalDurationSeconds / 60).floor();
    return '$minutes mins';
  }
}
