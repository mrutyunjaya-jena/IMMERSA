import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/spatial_model.dart';
import '../services/audio_player_service.dart';
import '../services/library_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/spectrum_visualizer_widget.dart';

class HomeScreen extends StatelessWidget {
  final Function(int pageIndex)? onNavigateToTab;
  final VoidCallback? onOpenNowPlaying;

  const HomeScreen({
    super.key,
    this.onNavigateToTab,
    this.onOpenNowPlaying,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final library = context.watch<LibraryService>();

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 650;
          final horizPadding = isMobile ? 16.0 : 24.0;

          return CustomScrollView(
            slivers: [
              // Header App Bar
              SliverAppBar(
                floating: true,
                pinned: false,
                expandedHeight: 64.0,
                backgroundColor: ImmersaColors.background.withOpacity(0.95),
                flexibleSpace: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizPadding, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [ImmersaColors.neonCyan, ImmersaColors.neonPurple],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: ImmersaColors.neonCyanGlow.withOpacity(0.4),
                                  blurRadius: 10.0,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.waves, color: Colors.black, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'IMMERSA',
                                style: TextStyle(
                                  color: ImmersaColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                ),
                              ),
                              Text(
                                'IMMERSIVE AUDIO PLAYER',
                                style: TextStyle(
                                  color: ImmersaColors.neonCyan.withOpacity(0.9),
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Engine Status Indicator
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                        decoration: BoxDecoration(
                          color: ImmersaColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(16.0),
                          border: Border.all(color: ImmersaColors.neonEmerald.withOpacity(0.4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: ImmersaColors.neonEmerald,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isMobile ? 'ACTIVE' : 'RUST ENGINE',
                              style: const TextStyle(
                                color: ImmersaColors.neonEmerald,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Main Scrollable Body
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizPadding, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Visualizer Card
                      _buildHeroVisualizerCard(context, player, isMobile),
                      const SizedBox(height: 20),

                      // Quick Action Hub
                      const Text(
                        'IMMERSIVE SUITE',
                        style: TextStyle(
                          color: ImmersaColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildQuickActionGrid(context, player),
                      const SizedBox(height: 22),

                      // Device Music & Recent Tracks
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'DEVICE MUSIC & RECENT TRACKS',
                            style: TextStyle(
                              color: ImmersaColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          TextButton(
                            onPressed: () => onNavigateToTab?.call(1),
                            child: const Text('View All', style: TextStyle(color: ImmersaColors.neonCyan, fontSize: 11)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _buildFeaturedTrackList(context, library, player),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroVisualizerCard(BuildContext context, AudioPlayerService player, bool isMobile) {
    final track = player.currentTrack;
    final title = track?.title ?? 'IMMERSA Spatial Master';
    final artist = track?.artist ?? 'Acoustic Labs';

    return GlassCard(
      borderRadius: 18.0,
      borderColor: player.dspState.hifiMode
          ? ImmersaColors.sunsetGold.withOpacity(0.5)
          : ImmersaColors.neonCyan.withOpacity(0.4),
      hasGlow: true,
      glowColor: player.dspState.hifiMode
          ? ImmersaColors.sunsetGold.withOpacity(0.2)
          : ImmersaColors.neonCyanGlow.withOpacity(0.2),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: player.dspState.hifiMode
                          ? ImmersaColors.sunsetGold.withOpacity(0.2)
                          : ImmersaColors.neonCyan.withOpacity(0.2),
                    ),
                    child: Icon(
                      player.spatialState.mode == SpatialModeType.eightD
                          ? Icons.rotate_right
                          : (player.dspState.hifiMode ? Icons.verified : Icons.graphic_eq),
                      color: player.dspState.hifiMode
                          ? ImmersaColors.sunsetGold
                          : ImmersaColors.neonCyan,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    player.dspState.hifiMode
                        ? 'BIT-PERFECT HI-FI MODE'
                        : (player.spatialState.mode == SpatialModeType.eightD
                            ? '8D BINAURAL ORBIT'
                            : 'STUDIO DSP ACTIVE'),
                    style: TextStyle(
                      color: player.dspState.hifiMode
                          ? ImmersaColors.sunsetGold
                          : ImmersaColors.neonCyan,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),

              // Format Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: ImmersaColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  track?.audioQualityBadge ?? '96kHz / 24-bit',
                  style: const TextStyle(
                    color: ImmersaColors.textSecondary,
                    fontSize: 9.5,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Real-time FFT Spectrum Visualizer
          ClipRRect(
            borderRadius: BorderRadius.circular(10.0),
            child: SpectrumVisualizerWidget(
              data: player.visualizerData,
              style: VisualizerStyle.spectrumBars,
              height: isMobile ? 80.0 : 100.0,
            ),
          ),
          const SizedBox(height: 12),

          // Active Track Summary & Fast Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ImmersaColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      artist,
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

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      player.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                      color: ImmersaColors.neonCyan,
                      size: 38,
                    ),
                    onPressed: player.togglePlay,
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: ImmersaColors.glassBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                    ),
                    icon: const Icon(Icons.fullscreen, size: 16, color: ImmersaColors.textPrimary),
                    label: const Text('Open', style: TextStyle(color: ImmersaColors.textPrimary, fontSize: 11)),
                    onPressed: onOpenNowPlaying,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionGrid(BuildContext context, AudioPlayerService player) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth < 700 ? 2 : 4;
        final aspectRatio = constraints.maxWidth < 700 ? 2.4 : 2.2;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 10.0,
          mainAxisSpacing: 10.0,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: aspectRatio,
          children: [
            _buildActionCard(
              title: 'Audio Lab',
              subtitle: '10-Band EQ & DSP',
              icon: Icons.equalizer,
              color: ImmersaColors.neonCyan,
              onTap: () => onNavigateToTab?.call(2),
            ),
            _buildActionCard(
              title: 'Spatial 8D',
              subtitle: '360° Orbit Radar',
              icon: Icons.spatial_audio_off,
              color: ImmersaColors.neonPurple,
              onTap: () => onNavigateToTab?.call(3),
            ),
            _buildActionCard(
              title: 'AI Stem Studio',
              subtitle: 'Vocal / Split Stems',
              icon: Icons.alt_route,
              color: ImmersaColors.roseMagenta,
              onTap: () => onNavigateToTab?.call(4),
            ),
            _buildActionCard(
              title: 'Video Engine',
              subtitle: 'DSP Video Playback',
              icon: Icons.movie_creation_outlined,
              color: ImmersaColors.neonEmerald,
              onTap: () => onNavigateToTab?.call(5),
            ),
          ],
        );
      },
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      borderRadius: 12.0,
      borderColor: color.withOpacity(0.3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7.0),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ImmersaColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ImmersaColors.textSecondary,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedTrackList(
    BuildContext context,
    LibraryService library,
    AudioPlayerService player,
  ) {
    final tracks = library.tracks.take(5).toList();

    if (tracks.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(16.0),
        borderRadius: 14.0,
        child: Row(
          children: [
            const Icon(Icons.library_music_outlined, color: ImmersaColors.neonCyan, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('No local tracks found', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(
                    library.isScanning
                        ? 'Scanning device storage...'
                        : 'Tap to scan and index music files on your device',
                    style: const TextStyle(color: ImmersaColors.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ImmersaColors.neonCyan,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
              ),
              onPressed: library.isScanning ? null : () => library.autoScanDevice(),
              child: Text(library.isScanning ? 'Scanning' : 'Scan', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: tracks.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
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
            player.setQueue(library.tracks, startIndex: index);
          },
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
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
                            Image.memory(track.artworkBytes!, width: 38, height: 38, fit: BoxFit.cover),
                            if (isCurrent)
                              Container(
                                color: Colors.black45,
                                child: Icon(
                                  player.isPlaying ? Icons.pause : Icons.play_arrow,
                                  color: ImmersaColors.neonCyan,
                                  size: 18,
                                ),
                              ),
                          ],
                        ),
                      )
                    : Icon(
                        isCurrent && player.isPlaying ? Icons.pause : Icons.play_arrow,
                        color: isCurrent ? Colors.black : ImmersaColors.textPrimary,
                        size: 18,
                      ),
              ),
              const SizedBox(width: 10),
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
                    const SizedBox(height: 1),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: ImmersaColors.surfaceHighlight,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  track.formatName,
                  style: const TextStyle(
                    color: ImmersaColors.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
