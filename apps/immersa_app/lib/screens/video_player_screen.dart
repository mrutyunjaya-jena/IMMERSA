import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dsp_model.dart';
import '../models/spatial_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/spectrum_visualizer_widget.dart';

class VideoPlayerScreen extends StatefulWidget {
  final Function(int tabIndex)? onNavigateToTab;

  const VideoPlayerScreen({super.key, this.onNavigateToTab});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  final bool _isVideoModeActive = true;
  final double _aspectRatio = 16 / 9;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final track = player.currentTrack;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.movie_creation_outlined, color: ImmersaColors.neonEmerald, size: 22),
            SizedBox(width: 10),
            Text(
              'VIDEO DSP ENGINE',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 650;

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Video Canvas Viewport
                  Center(
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 420),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(color: ImmersaColors.glassBorder, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: ImmersaColors.neonEmeraldGlow.withOpacity(0.2),
                            blurRadius: 24.0,
                          ),
                        ],
                      ),
                      child: AspectRatio(
                        aspectRatio: _aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Animated Video Grid / Hologram Placeholder
                            Container(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  colors: [
                                    ImmersaColors.surfaceElevated.withOpacity(0.6),
                                    Colors.black,
                                  ],
                                ),
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _isVideoModeActive ? Icons.videocam : Icons.music_note,
                                        color: ImmersaColors.neonEmerald.withOpacity(0.8),
                                        size: isMobile ? 44 : 56,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        track?.title ?? 'No Media Loaded',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: ImmersaColors.textPrimary,
                                          fontSize: isMobile ? 14 : 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Audio routed to IMMERSA DSP Pipeline',
                                        style: TextStyle(color: ImmersaColors.textMuted, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Real-time reactive bottom waveform overlay
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Opacity(
                                opacity: 0.7,
                                child: SpectrumVisualizerWidget(
                                  data: player.visualizerData,
                                  style: VisualizerStyle.fluidWaveform,
                                  height: 50.0,
                                  primaryColor: ImmersaColors.neonEmerald,
                                  secondaryColor: ImmersaColors.neonCyan,
                                ),
                              ),
                            ),

                            // Video Transport Controls Overlay
                            Positioned(
                              bottom: 8,
                              left: 10,
                              right: 10,
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      player.isPlaying ? Icons.pause : Icons.play_arrow,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                    onPressed: player.togglePlay,
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: const SliderThemeData(
                                        activeTrackColor: ImmersaColors.neonEmerald,
                                        inactiveTrackColor: Colors.white24,
                                        thumbColor: Colors.white,
                                        trackHeight: 3.0,
                                        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 4.5),
                                      ),
                                      child: Slider(
                                        value: player.durationSeconds > 0
                                            ? (player.positionSeconds / player.durationSeconds).clamp(0.0, 1.0)
                                            : 0.0,
                                        onChanged: (val) => player.seek(val * player.durationSeconds),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${player.positionFormatted} / ${player.durationFormatted}',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontFamily: 'monospace'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. Video Audio DSP Integration Controls
                  const Text(
                    'SYNCHRONIZED AUDIO DSP PIPELINE',
                    style: TextStyle(
                      color: ImmersaColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (isMobile) ...[
                    _buildCinemaCard(player),
                    const SizedBox(height: 10),
                    _buildDialogueCard(player),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(child: _buildCinemaCard(player)),
                        const SizedBox(width: 14),
                        Expanded(child: _buildDialogueCard(player)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),

                  // 3. Audio Extraction Action Card
                  GlassCard(
                    borderRadius: 14.0,
                    padding: const EdgeInsets.all(14.0),
                    child: isMobile
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.audio_file, color: ImmersaColors.sunsetGold, size: 22),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Extract Audio Track from Video',
                                      style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Extract lossless audio into IMMERSA Music Library or AI Stem Studio',
                                style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 11),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ImmersaColors.sunsetGold,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                                  ),
                                  onPressed: () => widget.onNavigateToTab?.call(4),
                                  child: const Text('Open in AI Studio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.audio_file, color: ImmersaColors.sunsetGold, size: 26),
                                  SizedBox(width: 14),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Extract Audio Track from Video',
                                        style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Extract lossless audio into IMMERSA Music Library or AI Stem Studio',
                                        style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: ImmersaColors.sunsetGold,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                                ),
                                onPressed: () => widget.onNavigateToTab?.call(4),
                                child: const Text('Open in AI Studio', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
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

  Widget _buildCinemaCard(AudioPlayerService player) {
    return GlassCard(
      onTap: () {
        player.setSpatialMode(SpatialModeType.immersive);
      },
      padding: const EdgeInsets.all(12.0),
      borderRadius: 14.0,
      borderColor: player.spatialState.mode == SpatialModeType.immersive
          ? ImmersaColors.neonEmerald
          : ImmersaColors.glassBorder,
      child: const Row(
        children: [
          Icon(Icons.theater_comedy, color: ImmersaColors.neonEmerald, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cinema Surround Sound',
                  style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                SizedBox(height: 2),
                Text(
                  'Immersive room acoustics for movie playback',
                  style: TextStyle(color: ImmersaColors.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogueCard(AudioPlayerService player) {
    return GlassCard(
      onTap: () {
        player.setEqPreset(EqPresetType.cinema);
        player.setTrebleBoost(true, 0.6);
      },
      padding: const EdgeInsets.all(12.0),
      borderRadius: 14.0,
      borderColor: ImmersaColors.neonCyan.withOpacity(0.5),
      child: const Row(
        children: [
          Icon(Icons.record_voice_over, color: ImmersaColors.neonCyan, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dialogue Clarity Boost',
                  style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                SizedBox(height: 2),
                Text(
                  'Enhance speech frequencies (1 kHz - 4 kHz)',
                  style: TextStyle(color: ImmersaColors.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
