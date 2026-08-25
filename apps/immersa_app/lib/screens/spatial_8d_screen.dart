import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/spatial_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/orbit_radar_widget.dart';

class Spatial8dScreen extends StatelessWidget {
  const Spatial8dScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final spatial = player.spatialState;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.spatial_audio_off, color: ImmersaColors.neonPurple, size: 22),
            SizedBox(width: 10),
            Text(
              'SPATIAL & 8D ENGINE',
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
          final isMobile = constraints.maxWidth < 750;
          final modeCrossAxis = constraints.maxWidth < 600 ? 2 : 3;
          final radarSize = (constraints.maxWidth - 48).clamp(200.0, 280.0);

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Spatial Mode Selector Grid
                  const Text(
                    'BINAURAL & SPATIAL MODES',
                    style: TextStyle(
                      color: ImmersaColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),

                  GridView.count(
                    crossAxisCount: modeCrossAxis,
                    crossAxisSpacing: 10.0,
                    mainAxisSpacing: 10.0,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: isMobile ? 2.2 : 2.4,
                    children: SpatialModeType.values.map((mode) {
                      final isSelected = spatial.mode == mode;
                      return GlassCard(
                        onTap: () => player.setSpatialMode(mode),
                        padding: const EdgeInsets.all(10.0),
                        borderRadius: 12.0,
                        borderColor: isSelected
                            ? (mode == SpatialModeType.eightD ? ImmersaColors.neonCyan : ImmersaColors.neonPurple)
                            : ImmersaColors.glassBorder,
                        backgroundColor: isSelected ? ImmersaColors.surfaceElevated : null,
                        hasGlow: isSelected,
                        glowColor: mode == SpatialModeType.eightD ? ImmersaColors.neonCyanGlow : ImmersaColors.neonPurpleGlow,
                        child: Row(
                          children: [
                            Icon(
                              mode == SpatialModeType.eightD
                                  ? Icons.rotate_right
                                  : (mode == SpatialModeType.off
                                      ? Icons.do_not_disturb_on_outlined
                                      : Icons.surround_sound),
                              color: isSelected
                                  ? (mode == SpatialModeType.eightD ? ImmersaColors.neonCyan : ImmersaColors.neonPurple)
                                  : ImmersaColors.textMuted,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mode.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected ? ImmersaColors.textPrimary : ImmersaColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    mode.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: ImmersaColors.textMuted, fontSize: 9),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // 2. 8D Orbit Radar & Controls
                  if (isMobile) ...[
                    // Mobile: Vertical Stack (Radar first, then Controls)
                    _buildRadarCard(player, radarSize),
                    const SizedBox(height: 16),
                    _buildControlsCard(player, spatial),
                  ] else ...[
                    // Desktop: Side-by-side Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: _buildRadarCard(player, 280.0),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 6,
                          child: _buildControlsCard(player, spatial),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRadarCard(AudioPlayerService player, double size) {
    return GlassCard(
      borderRadius: 16.0,
      borderColor: ImmersaColors.neonCyan.withOpacity(0.4),
      padding: const EdgeInsets.all(14.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.radar, color: ImmersaColors.neonCyan, size: 18),
                  SizedBox(width: 8),
                  Text(
                    '3D BINAURAL ORBIT RADAR',
                    style: TextStyle(
                      color: ImmersaColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: ImmersaColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(6.0),
                ),
                child: Text(
                  'AZ: ${player.visualizerData.orbitAzimuthDeg.toStringAsFixed(0)}° • ${player.visualizerData.orbitDistanceM.toStringAsFixed(1)}m',
                  style: const TextStyle(
                    color: ImmersaColors.neonCyan,
                    fontSize: 10,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Center(
            child: OrbitRadarWidget(
              azimuthDeg: player.visualizerData.orbitAzimuthDeg,
              distanceM: player.visualizerData.orbitDistanceM,
              isPlaying: player.isPlaying,
              clockwise: player.spatialState.clockwise,
              size: size,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Wear headphones for full binaural HRTF immersion',
            style: TextStyle(color: ImmersaColors.textMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsCard(AudioPlayerService player, SpatialState spatial) {
    return GlassCard(
      borderRadius: 16.0,
      padding: const EdgeInsets.all(14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '8D ORBIT PRESETS',
            style: TextStyle(
              color: ImmersaColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),

          // Preset Chips Wrap
          Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            children: OrbitPresetType.values.map((preset) {
              final isSel = spatial.preset == preset;
              return ChoiceChip(
                label: Text(preset.label, style: TextStyle(fontSize: 10, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                selected: isSel,
                selectedColor: ImmersaColors.neonCyan,
                backgroundColor: ImmersaColors.surfaceElevated,
                labelStyle: TextStyle(
                  color: isSel ? Colors.black : ImmersaColors.textSecondary,
                ),
                onSelected: (_) => player.set8dPreset(preset),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Rotation Speed Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Rotation Speed', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 12)),
              Text(
                '${spatial.orbitSpeedHz.toStringAsFixed(2)} Hz (${(spatial.orbitSpeedHz * 60.0).toStringAsFixed(0)} RPM)',
                style: const TextStyle(color: ImmersaColors.neonCyan, fontWeight: FontWeight.bold, fontSize: 11, fontFamily: 'monospace'),
              ),
            ],
          ),
          Slider(
            value: spatial.orbitSpeedHz,
            min: 0.02,
            max: 1.5,
            activeColor: ImmersaColors.neonCyan,
            onChanged: (val) => player.set8dSpeed(val),
          ),
          const SizedBox(height: 12),

          // Orbit Radius / Distance Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Orbit Radius', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 12)),
              Text(
                '${spatial.orbitRadiusM.toStringAsFixed(1)} m',
                style: const TextStyle(color: ImmersaColors.neonCyan, fontWeight: FontWeight.bold, fontSize: 11, fontFamily: 'monospace'),
              ),
            ],
          ),
          Slider(
            value: spatial.orbitRadiusM,
            min: 0.5,
            max: 6.0,
            activeColor: ImmersaColors.neonCyan,
            onChanged: (val) => player.set8dRadius(val),
          ),
          const SizedBox(height: 12),

          // Direction Segmented Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Direction', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 12)),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Clockwise ↻', style: TextStyle(fontSize: 10))),
                  ButtonSegment(value: false, label: Text('Counter ↺', style: TextStyle(fontSize: 10))),
                ],
                selected: {spatial.clockwise},
                onSelectionChanged: (set) => player.set8dDirection(set.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
                    if (states.contains(WidgetState.selected)) {
                      return ImmersaColors.neonPurple;
                    }
                    return ImmersaColors.surfaceElevated;
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
