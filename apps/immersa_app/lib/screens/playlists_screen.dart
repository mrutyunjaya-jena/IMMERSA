import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/playlist_model.dart';
import '../services/audio_player_service.dart';
import '../services/library_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryService>();
    final player = context.watch<AudioPlayerService>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.playlist_play, color: ImmersaColors.sunsetGold, size: 24),
            SizedBox(width: 10),
            Text(
              'PLAYLISTS & MIXES',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New Playlist',
            icon: const Icon(Icons.add_circle, color: ImmersaColors.sunsetGold, size: 26),
            onPressed: () => _showCreatePlaylistDialog(context, library),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: library.playlists.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.queue_music, color: ImmersaColors.textMuted, size: 52),
                    const SizedBox(height: 12),
                    const Text('No Playlists Created Yet', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    const Text('Create custom playlists to organize your favorite local audio tracks and DSP presets', textAlign: TextAlign.center, style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 12)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: ImmersaColors.sunsetGold, foregroundColor: Colors.black),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Create New Playlist', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () => _showCreatePlaylistDialog(context, library),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              itemCount: library.playlists.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final pl = library.playlists[index];

                return GlassCard(
                  padding: const EdgeInsets.all(14.0),
                  borderRadius: 14.0,
                  onTap: () => _openPlaylistDetails(context, pl, player, library),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10.0),
                          gradient: const LinearGradient(
                            colors: [ImmersaColors.sunsetGold, ImmersaColors.roseMagenta],
                          ),
                        ),
                        child: const Icon(Icons.queue_music, color: Colors.black, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pl.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ImmersaColors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pl.description.isNotEmpty ? pl.description : '${pl.trackCount} tracks',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 11),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${pl.trackCount} tracks • ${pl.totalDurationFormatted}',
                              style: const TextStyle(color: ImmersaColors.neonCyan, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.play_circle_fill, color: ImmersaColors.sunsetGold, size: 32),
                        onPressed: () {
                          if (pl.tracks.isNotEmpty) {
                            player.setQueue(pl.tracks, startIndex: 0);
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showCreatePlaylistDialog(BuildContext context, LibraryService library) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ImmersaColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        title: const Text('Create New Playlist', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Playlist Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description (Optional)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: ImmersaColors.textMuted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ImmersaColors.sunsetGold, foregroundColor: Colors.black),
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                library.createPlaylist(nameCtrl.text.trim(), description: descCtrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openPlaylistDetails(BuildContext context, Playlist pl, AudioPlayerService player, LibraryService library) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ImmersaColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pl.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ImmersaColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                        Text('${pl.tracks.length} tracks • ${pl.totalDurationFormatted}', style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 11)),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: ImmersaColors.sunsetGold, foregroundColor: Colors.black),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: () {
                      if (pl.tracks.isNotEmpty) {
                        player.setQueue(pl.tracks, startIndex: 0);
                        Navigator.pop(ctx);
                      }
                    },
                  ),
                ],
              ),
              const Divider(color: ImmersaColors.glassBorder, height: 20),
              if (pl.tracks.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32.0),
                    child: Text('This playlist is currently empty. Add tracks from Library.', style: TextStyle(color: ImmersaColors.textMuted, fontSize: 12)),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: pl.tracks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final track = pl.tracks[index];
                      return GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                        onTap: () {
                          player.setQueue(pl.tracks, startIndex: index);
                          Navigator.pop(ctx);
                        },
                        child: Row(
                          children: [
                            Text('${index + 1}', style: const TextStyle(color: ImmersaColors.textMuted, fontSize: 11)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 10)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: ImmersaColors.textMuted, size: 18),
                              onPressed: () {
                                library.removeTrackFromPlaylist(pl.id, track.filePath);
                                Navigator.pop(ctx);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
