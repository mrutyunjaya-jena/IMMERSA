import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/spatial_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/spectrum_visualizer_widget.dart';

class NowPlayingScreen extends StatelessWidget {
  final VoidCallback? onBack;
  final Function(int tabIndex)? onNavigateToTab;

  const NowPlayingScreen({
    super.key,
    this.onBack,
    this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final track = player.currentTrack;

    final title = track?.title ?? 'IMMERSA Spatial Reference';
    final artist = track?.artist ?? 'Acoustic Lab';
    final album = track?.album ?? 'Reference Series';

    return Scaffold(
      backgroundColor: ImmersaColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, size: 28),
          onPressed: onBack,
        ),
        title: const Text(
          'NOW PLAYING',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.queue_music),
            onPressed: () => onNavigateToTab?.call(1),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final artSize = (constraints.maxWidth * 0.68).clamp(180.0, 290.0);

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Holographic Dynamic Artwork Card
                  Center(
                    child: Container(
                      width: artSize,
                      height: artSize,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20.0),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            ImmersaColors.neonPurple,
                            ImmersaColors.neonCyan,
                            ImmersaColors.surfaceElevated,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: player.dspState.hifiMode
                                ? ImmersaColors.sunsetGold.withOpacity(0.35)
                                : ImmersaColors.neonCyanGlow.withOpacity(0.35),
                            blurRadius: 28.0,
                            spreadRadius: 2.0,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Vinyl Grooves
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.12),
                                width: 1.2,
                              ),
                            ),
                            width: artSize * 0.85,
                            height: artSize * 0.85,
                          ),

                          // Center Artwork or Icon
                          if (track?.artworkBytes != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20.0),
                              child: Image.memory(track!.artworkBytes!, fit: BoxFit.cover),
                            )
                          else
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  player.spatialState.mode == SpatialModeType.eightD
                                      ? Icons.rotate_right
                                      : Icons.album,
                                  color: Colors.white,
                                  size: artSize * 0.28,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  track?.formatName ?? 'HI-RES',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2.0,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),

                          // Hi-Fi / 8D overlay badge
                          Positioned(
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.75),
                                borderRadius: BorderRadius.circular(16.0),
                                border: Border.all(
                                  color: player.dspState.hifiMode
                                      ? ImmersaColors.sunsetGold
                                      : ImmersaColors.neonCyan,
                                ),
                              ),
                              child: Text(
                                player.dspState.hifiMode
                                    ? 'BIT-PERFECT HI-FI'
                                    : (player.spatialState.mode == SpatialModeType.eightD
                                        ? '8D ORBITAL AUDIO'
                                        : 'IMMERSA DSP'),
                                style: TextStyle(
                                  color: player.dspState.hifiMode
                                      ? ImmersaColors.sunsetGold
                                      : ImmersaColors.neonCyan,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. Track Title & Artist
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ImmersaColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$artist • $album',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ImmersaColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Audio Mode Switcher Chips (Scrollable)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildModeChip(
                          context: context,
                          label: 'Hi-Fi (Bypass)',
                          isSelected: player.dspState.hifiMode,
                          activeColor: ImmersaColors.sunsetGold,
                          onTap: () => player.setHifiMode(!player.dspState.hifiMode),
                        ),
                        const SizedBox(width: 8),
                        _buildModeChip(
                          context: context,
                          label: 'Studio DSP',
                          isSelected: !player.dspState.hifiMode &&
                              player.spatialState.mode == SpatialModeType.off,
                          activeColor: ImmersaColors.neonEmerald,
                          onTap: () {
                            player.setHifiMode(false);
                            player.setSpatialMode(SpatialModeType.off);
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildModeChip(
                          context: context,
                          label: 'Spatial 3D',
                          isSelected: player.spatialState.mode == SpatialModeType.spatial ||
                              player.spatialState.mode == SpatialModeType.immersive,
                          activeColor: ImmersaColors.neonPurple,
                          onTap: () => player.setSpatialMode(SpatialModeType.spatial),
                        ),
                        const SizedBox(width: 8),
                        _buildModeChip(
                          context: context,
                          label: '8D Orbit',
                          isSelected: player.spatialState.mode == SpatialModeType.eightD,
                          activeColor: ImmersaColors.neonCyan,
                          onTap: () => player.setSpatialMode(SpatialModeType.eightD),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Real-time Reactive Spectrum Visualizer
                  SpectrumVisualizerWidget(
                    data: player.visualizerData,
                    style: VisualizerStyle.spectrumBars,
                    height: 64.0,
                  ),
                  const SizedBox(height: 12),

                  // 5. Interactive Timeline Scrub Bar
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: player.dspState.hifiMode
                          ? ImmersaColors.sunsetGold
                          : (player.spatialState.mode == SpatialModeType.eightD
                              ? ImmersaColors.neonCyan
                              : ImmersaColors.neonEmerald),
                      inactiveTrackColor: ImmersaColors.surfaceElevated,
                      thumbColor: Colors.white,
                      trackHeight: 3.5,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                    ),
                    child: Slider(
                      value: player.durationSeconds > 0
                          ? player.positionSeconds.clamp(0.0, player.durationSeconds)
                          : 0.0,
                      min: 0.0,
                      max: player.durationSeconds > 0 ? player.durationSeconds : 1.0,
                      onChanged: (val) => player.seek(val),
                    ),
                  ),

                  // Elapsed & Remaining Time labels
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          player.positionFormatted,
                          style: const TextStyle(
                            color: ImmersaColors.textMuted,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                        Text(
                          player.durationFormatted,
                          style: const TextStyle(
                            color: ImmersaColors.textMuted,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6. Master Transport Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.shuffle,
                          color: player.isShuffle ? ImmersaColors.neonCyan : ImmersaColors.textMuted,
                          size: 22,
                        ),
                        onPressed: player.toggleShuffle,
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_previous, color: ImmersaColors.textPrimary, size: 32),
                        onPressed: player.previousTrack,
                      ),
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [ImmersaColors.neonCyan, ImmersaColors.neonPurple],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: ImmersaColors.neonCyanGlow.withOpacity(0.5),
                              blurRadius: 18.0,
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: Icon(
                            player.isPlaying ? Icons.pause : Icons.play_arrow,
                            color: Colors.black,
                            size: 32,
                          ),
                          onPressed: player.togglePlay,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next, color: ImmersaColors.textPrimary, size: 32),
                        onPressed: player.nextTrack,
                      ),
                      IconButton(
                        icon: Icon(
                          player.repeatMode == ImmersaRepeatMode.one
                              ? Icons.repeat_one
                              : Icons.repeat,
                          color: player.repeatMode != ImmersaRepeatMode.off
                              ? ImmersaColors.neonCyan
                              : ImmersaColors.textMuted,
                          size: 22,
                        ),
                        onPressed: player.toggleRepeat,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 7. Volume Fader Row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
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
                        Expanded(
                          child: SliderTheme(
                            data: const SliderThemeData(
                              activeTrackColor: ImmersaColors.neonCyan,
                              inactiveTrackColor: ImmersaColors.surfaceElevated,
                              thumbColor: Colors.white,
                              trackHeight: 3.0,
                              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 4.5),
                            ),
                            child: Slider(
                              value: player.isMuted ? 0.0 : player.volume,
                              min: 0.0,
                              max: 1.5,
                              onChanged: (val) => player.setVolume(val),
                            ),
                          ),
                        ),
                        Text(
                          '${((player.isMuted ? 0.0 : player.volume) * 100).toInt()}%',
                          style: const TextStyle(
                            color: ImmersaColors.textMuted,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 8. Quick Shortcuts Bar (Audio Lab / Spatial 8D / AI Studio)
                  Row(
                    children: [
                      Expanded(
                        child: GlassCard(
                          onTap: () {
                            onBack?.call();
                            onNavigateToTab?.call(2); // Audio Lab
                          },
                          padding: const EdgeInsets.symmetric(vertical: 10.0),
                          child: const Column(
                            children: [
                              Icon(Icons.equalizer, color: ImmersaColors.neonCyan, size: 20),
                              SizedBox(height: 4),
                              Text('10-Band EQ', style: TextStyle(color: ImmersaColors.textPrimary, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GlassCard(
                          onTap: () {
                            onBack?.call();
                            onNavigateToTab?.call(3); // Spatial 8D
                          },
                          padding: const EdgeInsets.symmetric(vertical: 10.0),
                          child: const Column(
                            children: [
                              Icon(Icons.spatial_audio_off, color: ImmersaColors.neonPurple, size: 20),
                              SizedBox(height: 4),
                              Text('8D Orbit', style: TextStyle(color: ImmersaColors.textPrimary, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GlassCard(
                          onTap: () {
                            onBack?.call();
                            onNavigateToTab?.call(4); // AI Studio
                          },
                          padding: const EdgeInsets.symmetric(vertical: 10.0),
                          child: const Column(
                            children: [
                              Icon(Icons.alt_route, color: ImmersaColors.roseMagenta, size: 20),
                              SizedBox(height: 4),
                              Text('AI Stems', style: TextStyle(color: ImmersaColors.textPrimary, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildModeChip({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.2) : ImmersaColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isSelected ? activeColor : ImmersaColors.glassBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withOpacity(0.3),
                    blurRadius: 10.0,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? activeColor : ImmersaColors.textSecondary,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
