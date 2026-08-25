import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/spatial_model.dart';
import '../models/stem_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';

class AiStudioScreen extends StatelessWidget {
  const AiStudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final stemState = player.stemState;
    final spatial = player.spatialState;
    final track = player.currentTrack;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI VOCAL & KARAOKE',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Reset All',
            icon: const Icon(Icons.refresh, color: ImmersaColors.textMuted),
            onPressed: () {
              player.resetStemMix();
              player.setSpatialMode(SpatialModeType.off);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Track Banner
            GlassCard(
              borderRadius: 14.0,
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.0),
                      gradient: const LinearGradient(
                        colors: [ImmersaColors.roseMagenta, ImmersaColors.neonPurple],
                      ),
                    ),
                    child: track?.artworkBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10.0),
                            child: Image.memory(track!.artworkBytes!, fit: BoxFit.cover),
                          )
                        : const Icon(Icons.music_note, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track?.title ?? 'No Track Playing',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track?.artist ?? 'Select a song from Library',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 1-Tap Quick Modes
            const Text(
              'QUICK MODES',
              style: TextStyle(
                color: ImmersaColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                // Karaoke Mode
                Expanded(
                  child: _ModeTile(
                    icon: Icons.mic_off,
                    title: 'Karaoke',
                    subtitle: 'Remove Vocals',
                    color: ImmersaColors.neonCyan,
                    isActive: stemState.channels[StemIndex.vocals]?.muted == true ||
                        (stemState.channels[StemIndex.vocals]?.volume == 0.0 &&
                            stemState.channels[StemIndex.drums]?.volume != 0.0),
                    onTap: player.setInstrumentalOnly,
                  ),
                ),
                const SizedBox(width: 10),
                // Vocal Only Mode
                Expanded(
                  child: _ModeTile(
                    icon: Icons.record_voice_over,
                    title: 'Vocal Only',
                    subtitle: 'Acapella',
                    color: ImmersaColors.roseMagenta,
                    isActive: stemState.channels[StemIndex.vocals]?.solo == true,
                    onTap: player.setVocalOnly,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                // 8D Spatial Orbit Mode
                Expanded(
                  child: _ModeTile(
                    icon: Icons.spatial_audio,
                    title: '8D Spatial',
                    subtitle: '360° Orbit',
                    color: ImmersaColors.neonEmerald,
                    isActive: spatial.mode == SpatialModeType.eightD,
                    onTap: () {
                      if (spatial.mode == SpatialModeType.eightD) {
                        player.setSpatialMode(SpatialModeType.off);
                      } else {
                        player.setSpatialMode(SpatialModeType.eightD);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                // Original Mix Mode
                Expanded(
                  child: _ModeTile(
                    icon: Icons.graphic_eq,
                    title: 'Original',
                    subtitle: 'Full Mix',
                    color: ImmersaColors.neonPurple,
                    isActive: !stemState.isSeparated && spatial.mode == SpatialModeType.off,
                    onTap: () {
                      player.resetStemMix();
                      player.setSpatialMode(SpatialModeType.off);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 4-Stem Level Sliders
            const Text(
              'STEM CHANNELS',
              style: TextStyle(
                color: ImmersaColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),

            _StemSliderCard(
              title: 'Vocals',
              icon: Icons.mic,
              color: ImmersaColors.roseMagenta,
              channel: stemState.channels[StemIndex.vocals]!,
              onVolumeChanged: (v) => player.setStemVolume(StemIndex.vocals, v),
              onMuteToggled: (m) => player.setStemMute(StemIndex.vocals, m),
            ),
            const SizedBox(height: 8),

            _StemSliderCard(
              title: 'Drums & Beats',
              icon: Icons.album,
              color: ImmersaColors.neonCyan,
              channel: stemState.channels[StemIndex.drums]!,
              onVolumeChanged: (v) => player.setStemVolume(StemIndex.drums, v),
              onMuteToggled: (m) => player.setStemMute(StemIndex.drums, m),
            ),
            const SizedBox(height: 8),

            _StemSliderCard(
              title: 'Bass Line',
              icon: Icons.speaker,
              color: ImmersaColors.sunsetGold,
              channel: stemState.channels[StemIndex.bass]!,
              onVolumeChanged: (v) => player.setStemVolume(StemIndex.bass, v),
              onMuteToggled: (m) => player.setStemMute(StemIndex.bass, m),
            ),
            const SizedBox(height: 8),

            _StemSliderCard(
              title: 'Instruments & Synth',
              icon: Icons.piano,
              color: ImmersaColors.neonPurple,
              channel: stemState.channels[StemIndex.other]!,
              onVolumeChanged: (v) => player.setStemVolume(StemIndex.other, v),
              onMuteToggled: (m) => player.setStemMute(StemIndex.other, m),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _ModeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.0),
          color: isActive ? color.withOpacity(0.18) : ImmersaColors.surfaceElevated,
          border: Border.all(
            color: isActive ? color : ImmersaColors.glassBorder,
            width: isActive ? 1.8 : 1.0,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.25),
                    blurRadius: 12.0,
                    spreadRadius: 1.0,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? color : color.withOpacity(0.15),
              ),
              child: Icon(
                icon,
                color: isActive ? Colors.black : color,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isActive ? Colors.white : ImmersaColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isActive ? color : ImmersaColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StemSliderCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final StemChannelState channel;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<bool> onMuteToggled;

  const _StemSliderCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.channel,
    required this.onVolumeChanged,
    required this.onMuteToggled,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveVol = channel.muted ? 0.0 : channel.volume;
    final percent = (effectiveVol * 100).toInt();

    return GlassCard(
      borderRadius: 12.0,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      borderColor: channel.muted ? Colors.white10 : color.withOpacity(0.3),
      child: Row(
        children: [
          Icon(icon, color: channel.muted ? ImmersaColors.textMuted : color, size: 20),
          const SizedBox(width: 10),
          SizedBox(
            width: 90,
            child: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                color: channel.muted ? ImmersaColors.textMuted : ImmersaColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: color,
                inactiveTrackColor: ImmersaColors.surfaceHighlight,
                thumbColor: color,
                trackHeight: 3.5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12.0),
              ),
              child: Slider(
                value: effectiveVol.clamp(0.0, 1.5),
                min: 0.0,
                max: 1.5,
                onChanged: (v) {
                  if (channel.muted) onMuteToggled(false);
                  onVolumeChanged(v);
                },
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$percent%',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: channel.muted ? ImmersaColors.textMuted : color,
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: Icon(
              channel.muted ? Icons.volume_off : Icons.volume_up,
              color: channel.muted ? ImmersaColors.roseMagenta : ImmersaColors.textMuted,
              size: 18,
            ),
            onPressed: () => onMuteToggled(!channel.muted),
          ),
        ],
      ),
    );
  }
}
