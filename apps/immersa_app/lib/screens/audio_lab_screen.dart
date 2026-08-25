import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dsp_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';
import 'diagnostics_screen.dart';

class AudioLabScreen extends StatelessWidget {
  const AudioLabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final dsp = player.dspState;

    final presets = [
      {'name': 'Flat', 'preset': EqPresetType.flat, 'icon': Icons.horizontal_rule},
      {'name': 'Bass Boost', 'preset': EqPresetType.bassBoost, 'icon': Icons.speaker},
      {'name': 'Vocal', 'preset': EqPresetType.vocal, 'icon': Icons.record_voice_over},
      {'name': 'Rock', 'preset': EqPresetType.rock, 'icon': Icons.electric_bolt},
      {'name': 'Pop', 'preset': EqPresetType.pop, 'icon': Icons.star},
      {'name': 'EDM', 'preset': EqPresetType.edm, 'icon': Icons.nightlife},
      {'name': 'Hip-Hop', 'preset': EqPresetType.hipHop, 'icon': Icons.headphones},
      {'name': 'Cinema', 'preset': EqPresetType.cinema, 'icon': Icons.movie},
      {'name': 'Classical', 'preset': EqPresetType.classical, 'icon': Icons.piano},
    ];

    final freqLabels = ['31', '63', '125', '250', '500', '1k', '2k', '4k', '8k', '16k'];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'EQUALIZER & SOUND LAB',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Audio Diagnostics & Tests',
            icon: const Icon(Icons.monitor_heart, color: ImmersaColors.neonEmerald, size: 20),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DiagnosticsScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Reset to Flat',
            icon: const Icon(Icons.refresh, color: ImmersaColors.textMuted),
            onPressed: () => player.setEqPreset(EqPresetType.flat),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Presets Horizontal Row
            const Text(
              'GENRE PRESETS',
              style: TextStyle(
                color: ImmersaColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),

            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: presets.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final p = presets[index];
                  final isSelected = dsp.eqPreset == p['preset'];
                  return ChoiceChip(
                    avatar: Icon(
                      p['icon'] as IconData,
                      size: 14,
                      color: isSelected ? Colors.black : ImmersaColors.neonCyan,
                    ),
                    label: Text(
                      p['name'] as String,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.black : ImmersaColors.textPrimary,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: ImmersaColors.neonCyan,
                    backgroundColor: ImmersaColors.surfaceElevated,
                    onSelected: (_) => player.setEqPreset(p['preset'] as EqPresetType),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // 10-Band EQ Sliders Container
            GlassCard(
              borderRadius: 16.0,
              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 14.0),
              borderColor: ImmersaColors.neonCyan.withOpacity(0.35),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.tune, color: ImmersaColors.neonCyan, size: 18),
                          SizedBox(width: 8),
                          Text(
                            '10-BAND GRAPHIC EQUALIZER',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: ImmersaColors.textPrimary,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        dsp.eqPreset.label.toUpperCase(),
                        style: const TextStyle(
                          color: ImmersaColors.neonCyan,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Horizontal scrollable vertical sliders
                  SizedBox(
                    height: 180,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: List.generate(dsp.eqGains.length, (i) {
                          final gain = dsp.eqGains[i];
                          return Container(
                            width: 36,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              children: [
                                Text(
                                  '${gain > 0 ? '+' : ''}${gain.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: gain != 0 ? ImmersaColors.neonCyan : ImmersaColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: RotatedBox(
                                    quarterTurns: 3,
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        activeTrackColor: ImmersaColors.neonCyan,
                                        inactiveTrackColor: ImmersaColors.surfaceHighlight,
                                        thumbColor: ImmersaColors.neonCyan,
                                        trackHeight: 3.0,
                                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 10.0),
                                      ),
                                      child: Slider(
                                        value: gain.clamp(-12.0, 12.0),
                                        min: -12.0,
                                        max: 12.0,
                                        onChanged: (v) => player.setEqBand(i, v),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  freqLabels[i],
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    color: ImmersaColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Sound Boosters
            const Text(
              'SOUND ENHANCERS',
              style: TextStyle(
                color: ImmersaColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),

            // Bass Boost Card
            _BoosterCard(
              title: 'Bass Boost',
              subtitle: 'Punchy low-frequency sub bass',
              icon: Icons.speaker,
              color: ImmersaColors.sunsetGold,
              enabled: dsp.bassBoostEnabled,
              value: dsp.bassBoostAmount,
              onToggle: (val) => player.setBassBoost(val, dsp.bassBoostAmount),
              onChanged: (val) => player.setBassBoost(true, val),
            ),
            const SizedBox(height: 10),

            // Treble Boost Card
            _BoosterCard(
              title: 'Treble Exciter',
              subtitle: 'Crystal clear high-frequency air',
              icon: Icons.graphic_eq,
              color: ImmersaColors.neonCyan,
              enabled: dsp.trebleBoostEnabled,
              value: dsp.trebleBoostAmount,
              onToggle: (val) => player.setTrebleBoost(val, dsp.trebleBoostAmount),
              onChanged: (val) => player.setTrebleBoost(true, val),
            ),
            const SizedBox(height: 10),

            // 3D Surround Widener Card
            _BoosterCard(
              title: '3D Surround Widener',
              subtitle: 'Expands stereo width into room stage',
              icon: Icons.surround_sound,
              color: ImmersaColors.neonPurple,
              enabled: dsp.stereoWidenerEnabled,
              value: (dsp.stereoWidth / 2.5).clamp(0.0, 1.0),
              onToggle: (val) => player.setStereoWidener(val, dsp.stereoWidth),
              onChanged: (val) => player.setStereoWidener(true, val * 2.5),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _BoosterCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool enabled;
  final double value;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onChanged;

  const _BoosterCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.value,
    required this.onToggle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 14.0,
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      borderColor: enabled ? color.withOpacity(0.5) : null,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: enabled ? color.withOpacity(0.2) : ImmersaColors.surfaceHighlight,
                ),
                child: Icon(icon, color: enabled ? color : ImmersaColors.textMuted, size: 18),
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
                        fontSize: 13.5,
                        color: enabled ? Colors.white : ImmersaColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              Switch(
                value: enabled,
                activeColor: color,
                onChanged: onToggle,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 6),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: color,
                inactiveTrackColor: ImmersaColors.surfaceHighlight,
                thumbColor: color,
                trackHeight: 3.5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12.0),
              ),
              child: Slider(
                value: value.clamp(0.0, 1.0),
                min: 0.0,
                max: 1.0,
                onChanged: onChanged,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
