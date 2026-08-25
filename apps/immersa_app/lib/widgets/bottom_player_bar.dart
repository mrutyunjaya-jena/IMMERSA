import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/spatial_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import 'glass_card.dart';

class BottomPlayerBar extends StatelessWidget {
  final VoidCallback? onExpandNowPlaying;

  const BottomPlayerBar({
    super.key,
    this.onExpandNowPlaying,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final track = player.currentTrack;

    final title = track?.title ?? 'No Track Loaded';
    final artist = track?.artist ?? 'Select a track from Library';

    final progress = player.durationSeconds > 0
        ? (player.positionSeconds / player.durationSeconds).clamp(0.0, 1.0)
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 650;

        return GlassCard(
          margin: EdgeInsets.zero,
          padding: EdgeInsets.zero,
          borderRadius: 0,
          borderColor: ImmersaColors.glassBorder,
          backgroundColor: ImmersaColors.surface.withOpacity(0.96),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Reactive Audio Progress Line
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  final box = context.findRenderObject() as RenderBox?;
                  if (box != null && player.durationSeconds > 0) {
                    final localPos = details.localPosition.dx;
                    final ratio = (localPos / box.size.width).clamp(0.0, 1.0);
                    player.seek(ratio * player.durationSeconds);
                  }
                },
                child: SizedBox(
                  height: 3.0,
                  width: double.infinity,
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      player.dspState.hifiMode
                          ? ImmersaColors.sunsetGold
                          : (player.spatialState.mode == SpatialModeType.eightD
                              ? ImmersaColors.neonCyan
                              : ImmersaColors.neonPurple),
                    ),
                  ),
                ),
              ),

              // Main Control Content
              if (isMobile)
                _buildMobilePlayerRow(context, player, track, title, artist)
              else
                _buildDesktopPlayerRow(context, player, track, title, artist),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobilePlayerRow(
    BuildContext context,
    AudioPlayerService player,
    dynamic track,
    String title,
    String artist,
  ) {
    return InkWell(
      onTap: onExpandNowPlaying,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
        child: Row(
          children: [
            // Album Art Thumbnail
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.0),
                gradient: const LinearGradient(
                  colors: [ImmersaColors.neonPurple, ImmersaColors.neonCyan],
                ),
                boxShadow: [
                  BoxShadow(
                    color: ImmersaColors.neonCyanGlow.withOpacity(0.3),
                    blurRadius: 8.0,
                  ),
                ],
              ),
              child: track?.artworkBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8.0),
                      child: Image.memory(track!.artworkBytes!, fit: BoxFit.cover),
                    )
                  : const Icon(Icons.music_note, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),

            // Track metadata
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ImmersaColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ImmersaColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      if (player.dspState.hifiMode) ...[
                        const SizedBox(width: 6),
                        _buildModeBadge('HI-FI', ImmersaColors.sunsetGold),
                      ] else if (player.spatialState.mode == SpatialModeType.eightD) ...[
                        const SizedBox(width: 6),
                        _buildModeBadge('8D', ImmersaColors.neonCyan),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Mobile Quick Transport Controls
            IconButton(
              icon: Icon(
                player.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                color: ImmersaColors.neonCyan,
                size: 34,
              ),
              onPressed: player.togglePlay,
            ),
            IconButton(
              icon: const Icon(Icons.skip_next, color: ImmersaColors.textPrimary, size: 24),
              onPressed: player.nextTrack,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopPlayerRow(
    BuildContext context,
    AudioPlayerService player,
    dynamic track,
    String title,
    String artist,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Row(
        children: [
          // Album Art Thumbnail
          GestureDetector(
            onTap: onExpandNowPlaying,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10.0),
                gradient: const LinearGradient(
                  colors: [ImmersaColors.neonPurple, ImmersaColors.neonCyan],
                ),
              ),
              child: track?.artworkBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10.0),
                      child: Image.memory(track!.artworkBytes!, fit: BoxFit.cover),
                    )
                  : const Icon(Icons.music_note, color: Colors.white, size: 26),
            ),
          ),
          const SizedBox(width: 14),

          // Track details
          Expanded(
            child: GestureDetector(
              onTap: onExpandNowPlaying,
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
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ImmersaColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (player.dspState.hifiMode)
                        _buildModeBadge('HI-FI BIT-PERFECT', ImmersaColors.sunsetGold)
                      else if (player.spatialState.mode == SpatialModeType.eightD)
                        _buildModeBadge('8D ORBIT ACTIVE', ImmersaColors.neonCyan)
                      else if (player.spatialState.mode != SpatialModeType.off)
                        _buildModeBadge('SPATIAL 3D', ImmersaColors.neonEmerald),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Time Progress
          Text(
            '${player.positionFormatted} / ${player.durationFormatted}',
            style: const TextStyle(
              color: ImmersaColors.textMuted,
              fontSize: 12,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 16),

          // Playback Controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  Icons.shuffle,
                  color: player.isShuffle ? ImmersaColors.neonCyan : ImmersaColors.textMuted,
                  size: 20,
                ),
                onPressed: player.toggleShuffle,
              ),
              IconButton(
                icon: const Icon(Icons.skip_previous, color: ImmersaColors.textPrimary, size: 24),
                onPressed: player.previousTrack,
              ),
              Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [ImmersaColors.neonCyan, ImmersaColors.neonPurple],
                  ),
                ),
                child: IconButton(
                  icon: Icon(
                    player.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.black,
                    size: 26,
                  ),
                  onPressed: player.togglePlay,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.skip_next, color: ImmersaColors.textPrimary, size: 24),
                onPressed: player.nextTrack,
              ),
              IconButton(
                icon: Icon(
                  player.repeatMode == ImmersaRepeatMode.one
                      ? Icons.repeat_one
                      : (player.repeatMode == ImmersaRepeatMode.all
                          ? Icons.repeat
                          : Icons.repeat),
                  color: player.repeatMode != ImmersaRepeatMode.off
                      ? ImmersaColors.neonCyan
                      : ImmersaColors.textMuted,
                  size: 20,
                ),
                onPressed: player.toggleRepeat,
              ),
            ],
          ),
          const SizedBox(width: 16),

          // Volume Quick Slider
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  player.isMuted || player.volume == 0
                      ? Icons.volume_off
                      : Icons.volume_up,
                  color: ImmersaColors.textSecondary,
                  size: 20,
                ),
                onPressed: player.toggleMute,
              ),
              SizedBox(
                width: 90,
                child: SliderTheme(
                  data: const SliderThemeData(
                    activeTrackColor: ImmersaColors.neonCyan,
                    inactiveTrackColor: ImmersaColors.surfaceElevated,
                    thumbColor: Colors.white,
                    trackHeight: 3.0,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 5.0),
                  ),
                  child: Slider(
                    value: player.isMuted ? 0.0 : player.volume,
                    min: 0.0,
                    max: 1.5,
                    onChanged: (val) => player.setVolume(val),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(color: color.withOpacity(0.5), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
