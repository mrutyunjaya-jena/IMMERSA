import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import '../models/playlist_model.dart';
import '../models/track_metadata.dart';
import 'metadata_extractor.dart';

class LibraryService extends ChangeNotifier {
  final List<TrackMetadata> _tracks = [];
  final List<Playlist> _playlists = [];
  final Set<String> _scannedFolders = {};
  bool _isScanning = false;
  bool _hasPermission = true;
  String _searchQuery = '';
  int _scannedCount = 0;

  List<TrackMetadata> get tracks => _searchQuery.isEmpty
      ? List.unmodifiable(_tracks)
      : _tracks
          .where((t) =>
              t.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              t.artist.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              t.album.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();

  List<Playlist> get playlists => List.unmodifiable(_playlists);
  Set<String> get scannedFolders => Set.unmodifiable(_scannedFolders);
  bool get isScanning => _isScanning;
  bool get hasPermission => _hasPermission;
  String get searchQuery => _searchQuery;
  int get scannedCount => _scannedCount;

  // Albums grouping
  Map<String, List<TrackMetadata>> get albums {
    final map = <String, List<TrackMetadata>>{};
    for (final t in _tracks) {
      final key = t.album.isNotEmpty ? t.album : 'Unknown Album';
      map.putIfAbsent(key, () => []).add(t);
    }
    return map;
  }

  // Artists grouping
  Map<String, List<TrackMetadata>> get artists {
    final map = <String, List<TrackMetadata>>{};
    for (final t in _tracks) {
      final key = t.artist.isNotEmpty ? t.artist : 'Unknown Artist';
      map.putIfAbsent(key, () => []).add(t);
    }
    return map;
  }

  // Folders grouping
  Map<String, List<TrackMetadata>> get folders {
    final map = <String, List<TrackMetadata>>{};
    for (final t in _tracks) {
      final dir = p.dirname(t.filePath);
      map.putIfAbsent(dir, () => []).add(t);
    }
    return map;
  }

  LibraryService() {
    // Check and request storage permission on startup
    checkAndRequestPermissions();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Request runtime permissions for Android storage and audio
  Future<bool> checkAndRequestPermissions() async {
    if (Platform.isAndroid) {
      try {
        final statuses = await [
          Permission.audio,
          Permission.videos,
          Permission.storage,
        ].request();

        final audioGranted = statuses[Permission.audio]?.isGranted ?? false;
        final storageGranted = statuses[Permission.storage]?.isGranted ?? false;
        final videoGranted = statuses[Permission.videos]?.isGranted ?? false;

        _hasPermission = audioGranted || storageGranted || videoGranted;
      } catch (e) {
        debugPrint('[IMMERSA] Permission check warning: $e');
        _hasPermission = true;
      }
    } else {
      _hasPermission = true;
    }

    notifyListeners();

    if (_hasPermission) {
      await autoScanDevice();
    }

    return _hasPermission;
  }

  /// Open application settings page if permissions were permanently denied
  Future<void> openAppSettingsPage() async {
    await openAppSettings();
  }

  /// Automatically scan Android / Linux standard music directories
  Future<void> autoScanDevice() async {
    final List<String> candidatePaths = [];

    if (Platform.isAndroid) {
      candidatePaths.addAll([
        '/storage/emulated/0/Music',
        '/storage/emulated/0/Download',
        '/storage/emulated/0/Audio',
        '/storage/emulated/0/Recordings',
        '/storage/emulated/0/Podcasts',
        '/storage/emulated/0/Audiobooks',
        '/sdcard/Music',
        '/sdcard/Download',
        '/storage/emulated/0',
      ]);
    } else {
      final home = Platform.environment['HOME'] ?? '';
      if (home.isNotEmpty) {
        candidatePaths.addAll([
          p.join(home, 'Music'),
          p.join(home, 'Downloads'),
          p.join(home, 'Audio'),
        ]);
      }
    }

    _isScanning = true;
    notifyListeners();

    for (final folderPath in candidatePaths) {
      try {
        final dir = Directory(folderPath);
        if (await dir.exists()) {
          await scanFolder(folderPath, isAutoScan: true);
        }
      } catch (e) {
        debugPrint('[IMMERSA] AutoScan path $folderPath error: $e');
      }
    }

    _isScanning = false;
    notifyListeners();
  }

  Future<void> scanFolder(String dirPath, {bool isAutoScan = false}) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) return;

    if (!isAutoScan) {
      _isScanning = true;
      notifyListeners();
    }
    _scannedFolders.add(dirPath);

    try {
      final supportedExtensions = {
        '.mp3',
        '.wav',
        '.flac',
        '.aac',
        '.m4a',
        '.alac',
        '.ogg',
        '.opus',
        '.aiff',
        '.mp4',
        '.mkv',
        '.webm',
        '.mov'
      };

      await for (final entity in dir.list(recursive: true, followLinks: false).handleError((e) {
        debugPrint('[IMMERSA] Directory access warning: $e');
      })) {
        if (entity is File) {
          final ext = p.extension(entity.path).toLowerCase();
          if (supportedExtensions.contains(ext)) {
            final exists = _tracks.any((t) => t.filePath == entity.path);
            if (!exists) {
              final rawName = p.basenameWithoutExtension(entity.path);
              
              // Attempt to parse 'Artist - Title' format if present
              String parsedTitle = rawName;
              String parsedArtist = 'Unknown Artist';
              if (rawName.contains(' - ')) {
                final parts = rawName.split(' - ');
                parsedArtist = parts[0].trim();
                parsedTitle = parts.sublist(1).join(' - ').trim();
              }

              final parentDirName = p.basename(p.dirname(entity.path));
              final albumName = (parentDirName != 'Music' && parentDirName != 'Download' && parentDirName != '0')
                  ? parentDirName
                  : 'Local Storage';

              final artworkBytes = await AudioArtworkExtractor.extractArtwork(entity.path);

              final track = TrackMetadata(
                filePath: entity.path,
                title: parsedTitle,
                artist: parsedArtist,
                album: albumName,
                genre: 'Audio',
                durationSeconds: 0.0,
                sampleRate: 44100,
                channels: 2,
                bitDepth: 16,
                formatName: ext.replaceAll('.', '').toUpperCase(),
                hasArtwork: artworkBytes != null,
                artworkBytes: artworkBytes,
              );
              _tracks.add(track);
              _scannedCount++;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[IMMERSA] Scan folder error: $e');
    } finally {
      if (!isAutoScan) {
        _isScanning = false;
        notifyListeners();
      }
    }
  }

  void addTrack(TrackMetadata track) {
    if (!_tracks.any((t) => t.filePath == track.filePath)) {
      _tracks.add(track);
      notifyListeners();
    }
  }

  void createPlaylist(String name, {String description = ''}) {
    final pl = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
    );
    _playlists.add(pl);
    notifyListeners();
  }

  void addTrackToPlaylist(String playlistId, TrackMetadata track) {
    final pl = _playlists.firstWhere((p) => p.id == playlistId,
        orElse: () => _playlists.first);
    if (!pl.tracks.any((t) => t.filePath == track.filePath)) {
      pl.tracks.add(track);
      notifyListeners();
    }
  }

  void removeTrackFromPlaylist(String playlistId, String filePath) {
    final pl = _playlists.firstWhere((p) => p.id == playlistId,
        orElse: () => _playlists.first);
    pl.tracks.removeWhere((t) => t.filePath == filePath);
    notifyListeners();
  }

  void deletePlaylist(String playlistId) {
    _playlists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
  }
}
