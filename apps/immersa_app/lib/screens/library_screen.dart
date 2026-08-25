import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/track_metadata.dart';
import '../services/audio_player_service.dart';
import '../services/library_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryService>();
    final player = context.watch<AudioPlayerService>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.library_music, color: ImmersaColors.neonCyan, size: 22),
            SizedBox(width: 10),
            Text(
              'MEDIA LIBRARY',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          // Auto Scan Device Storage Action
          IconButton(
            tooltip: 'Rescan Device Storage',
            icon: library.isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: ImmersaColors.neonCyan),
                  )
                : const Icon(Icons.sync, color: ImmersaColors.neonCyan),
            onPressed: library.isScanning ? null : () => library.autoScanDevice(),
          ),
          // Custom Folder Scan Dialog
          IconButton(
            tooltip: 'Scan Specific Folder',
            icon: const Icon(Icons.folder_open, color: ImmersaColors.textSecondary),
            onPressed: () => _showScanFolderDialog(context, library),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: ImmersaColors.neonCyan,
          labelColor: ImmersaColors.neonCyan,
          unselectedLabelColor: ImmersaColors.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          tabs: const [
            Tab(text: 'SONGS'),
            Tab(text: 'ALBUMS'),
            Tab(text: 'ARTISTS'),
            Tab(text: 'FOLDERS'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search tracks, artists, albums, or audio formats...',
                hintStyle: const TextStyle(color: ImmersaColors.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: ImmersaColors.neonCyan, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          library.setSearchQuery('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: ImmersaColors.surface.withOpacity(0.8),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: const BorderSide(color: ImmersaColors.glassBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: const BorderSide(color: ImmersaColors.glassBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: const BorderSide(color: ImmersaColors.neonCyan),
                ),
              ),
              onChanged: (val) => library.setSearchQuery(val),
            ),
          ),

          // Scanning indicator banner
          if (library.isScanning)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              decoration: BoxDecoration(
                color: ImmersaColors.neonCyan.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(color: ImmersaColors.neonCyan.withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: ImmersaColors.neonCyan),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Scanning local device storage for music files...',
                    style: TextStyle(color: ImmersaColors.neonCyan, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Songs List
                _buildSongsList(context, library, player),

                // Tab 2: Albums Grid
                _buildAlbumsGrid(context, library, player),

                // Tab 3: Artists List
                _buildArtistsList(context, library, player),

                // Tab 4: Folders List
                _buildFoldersList(context, library, player),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSongsList(BuildContext context, LibraryService library, AudioPlayerService player) {
    final tracks = library.tracks;

    if (!library.hasPermission) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.folder_shared_outlined, color: ImmersaColors.sunsetGold, size: 52),
              const SizedBox(height: 14),
              const Text(
                'Storage Permission Required',
                style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              const Text(
                'IMMERSA needs permission to access your local audio files to build your media library.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: ImmersaColors.neonCyan, foregroundColor: Colors.black),
                icon: const Icon(Icons.lock_open, size: 18),
                label: const Text('Grant Storage Access', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => library.checkAndRequestPermissions(),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => library.openAppSettingsPage(),
                child: const Text('Open App Settings', style: TextStyle(color: ImmersaColors.textMuted, fontSize: 11)),
              ),
            ],
          ),
        ),
      );
    }

    if (tracks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.music_off, color: ImmersaColors.textMuted, size: 48),
              const SizedBox(height: 12),
              const Text('No local audio tracks found', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 4),
              const Text(
                'Make sure your music files are placed in Music or Downloads folder on your device.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: ImmersaColors.neonCyan, foregroundColor: Colors.black),
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Scan Device Storage', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => library.autoScanDevice(),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      itemCount: tracks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final track = tracks[index];
        final isCurrent = player.currentTrack?.filePath == track.filePath;

        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          borderRadius: 12.0,
          borderColor: isCurrent ? ImmersaColors.neonCyan.withOpacity(0.6) : null,
          backgroundColor: isCurrent ? ImmersaColors.surfaceElevated : null,
          onTap: () {
            player.setQueue(tracks, startIndex: index);
          },
          child: Row(
            children: [
              // Track Artwork / Play Indicator
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.0),
                  gradient: LinearGradient(
                    colors: isCurrent
                        ? [ImmersaColors.neonCyan, ImmersaColors.neonPurple]
                        : [ImmersaColors.surfaceHighlight, ImmersaColors.surfaceElevated],
                  ),
                ),
                child: track.artworkBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Image.memory(track.artworkBytes!, width: 42, height: 42, fit: BoxFit.cover),
                            if (isCurrent)
                              Container(
                                color: Colors.black45,
                                child: Icon(
                                  player.isPlaying ? Icons.pause : Icons.play_arrow,
                                  color: ImmersaColors.neonCyan,
                                  size: 20,
                                ),
                              ),
                          ],
                        ),
                      )
                    : Icon(
                        isCurrent && player.isPlaying ? Icons.pause : Icons.music_note,
                        color: isCurrent ? Colors.black : ImmersaColors.textPrimary,
                        size: 20,
                      ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent ? ImmersaColors.neonCyan : ImmersaColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${track.artist} • ${track.album}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ImmersaColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              // Format Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: ImmersaColors.surfaceHighlight,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  track.audioQualityBadge,
                  style: const TextStyle(
                    color: ImmersaColors.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Inspector action button
              IconButton(
                icon: const Icon(Icons.info_outline, color: ImmersaColors.textMuted, size: 18),
                onPressed: () => _showTrackInspector(context, track),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlbumsGrid(BuildContext context, LibraryService library, AudioPlayerService player) {
    final albums = library.albums;

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth < 600 ? 2 : 3;

        return GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12.0,
            mainAxisSpacing: 12.0,
            childAspectRatio: 1.25,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final albumName = albums.keys.elementAt(index);
            final albumTracks = albums[albumName]!;

            return GlassCard(
              onTap: () {
                player.setQueue(albumTracks, startIndex: 0);
              },
              padding: const EdgeInsets.all(12.0),
              borderRadius: 14.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8.0),
                          gradient: const LinearGradient(
                            colors: [ImmersaColors.neonPurple, ImmersaColors.neonCyan],
                          ),
                        ),
                        child: albumTracks.any((t) => t.artworkBytes != null)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8.0),
                                child: Image.memory(
                                  albumTracks.firstWhere((t) => t.artworkBytes != null).artworkBytes!,
                                  width: 38,
                                  height: 38,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Icon(Icons.album, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              albumName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            Text(
                              albumTracks.first.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 10),
                            ),
                            Text(
                              '${albumTracks.length} tracks',
                              style: const TextStyle(color: ImmersaColors.neonCyan, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildArtistsList(BuildContext context, LibraryService library, AudioPlayerService player) {
    final artists = library.artists;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      itemCount: artists.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final artistName = artists.keys.elementAt(index);
        final artistTracks = artists[artistName]!;

        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          onTap: () => player.setQueue(artistTracks, startIndex: 0),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: ImmersaColors.surfaceHighlight,
                child: Icon(Icons.person, color: ImmersaColors.neonCyan, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      artistName,
                      style: const TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    Text('${artistTracks.length} tracks', style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill, color: ImmersaColors.neonCyan, size: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFoldersList(BuildContext context, LibraryService library, AudioPlayerService player) {
    final folders = library.folders;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      itemCount: folders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final folderPath = folders.keys.elementAt(index);
        final folderTracks = folders[folderPath]!;

        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          onTap: () => player.setQueue(folderTracks, startIndex: 0),
          child: Row(
            children: [
              const Icon(Icons.folder, color: ImmersaColors.sunsetGold, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      folderPath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    Text('${folderTracks.length} tracks', style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 10)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: ImmersaColors.textMuted, size: 18),
            ],
          ),
        );
      },
    );
  }

  void _showScanFolderDialog(BuildContext context, LibraryService library) {
    final defaultPath = Platform.isAndroid ? '/storage/emulated/0/Music' : '/home/mantu/Music';
    final folderCtrl = TextEditingController(text: defaultPath);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ImmersaColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        title: const Text('Scan Media Folder', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter path to local audio directory. MP3, WAV, FLAC, AAC, M4A, OGG, OPUS, and video files will be indexed.',
              style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: folderCtrl,
              decoration: const InputDecoration(
                labelText: 'Folder Path',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: ImmersaColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ImmersaColors.neonCyan, foregroundColor: Colors.black),
            onPressed: () {
              Navigator.pop(ctx);
              library.scanFolder(folderCtrl.text.trim());
            },
            child: const Text('Scan Directory'),
          ),
        ],
      ),
    );
  }

  void _showTrackInspector(BuildContext context, TrackMetadata track) {
    showModalBottomSheet(
      context: context,
      backgroundColor: ImmersaColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('METADATA INSPECTOR', style: TextStyle(color: ImmersaColors.neonCyan, fontWeight: FontWeight.bold, letterSpacing: 1.0, fontSize: 13)),
                IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const Divider(color: ImmersaColors.glassBorder),
            const SizedBox(height: 6),
            _buildInspectorRow('Title', track.title),
            _buildInspectorRow('Artist', track.artist),
            _buildInspectorRow('Album', track.album),
            _buildInspectorRow('Duration', track.durationFormatted),
            _buildInspectorRow('Format', track.formatName),
            _buildInspectorRow('File Path', track.filePath),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildInspectorRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(color: ImmersaColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: ImmersaColors.textPrimary, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
