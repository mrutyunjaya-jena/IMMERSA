import 'package:flutter/material.dart';
import '../models/stem_model.dart';
import '../theme/immersa_theme.dart';
import 'glass_card.dart';

class StemChannelStrip extends StatelessWidget {
  final StemChannelState state;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<bool> onMuteToggled;
  final ValueChanged<bool> onSoloToggled;
  final ValueChanged<double> onPanChanged;

  const StemChannelStrip({
    super.key,
    required this.state,
    required this.onVolumeChanged,
    required this.onMuteToggled,
    required this.onSoloToggled,
    required this.onPanChanged,
  });

  @override
  Widget build(BuildContext context) {
    final stem = state.stem;
    final color = stem.color;
    final volPct = (state.volume * 100).toInt();

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 14.0),
      borderRadius: 14.0,
      borderColor: state.solo
          ? ImmersaColors.sunsetGold.withOpacity(0.8)
          : (state.muted ? ImmersaColors.glassBorder : color.withOpacity(0.35)),
      child: Column(
        children: [
          // Stem Header
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(stem.icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                stem.title.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Solo & Mute Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Mute Button
              GestureDetector(
                onTap: () => onMuteToggled(!state.muted),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: state.muted ? ImmersaColors.deepRed : ImmersaColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(4.0),
                    border: Border.all(
                      color: state.muted ? ImmersaColors.deepRed : ImmersaColors.glassBorder,
                    ),
                  ),
                  child: Text(
                    'M',
                    style: TextStyle(
                      color: state.muted ? Colors.white : ImmersaColors.textMuted,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Solo Button
              GestureDetector(
                onTap: () => onSoloToggled(!state.solo),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: state.solo ? ImmersaColors.sunsetGold : ImmersaColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(4.0),
                    border: Border.all(
                      color: state.solo ? ImmersaColors.sunsetGold : ImmersaColors.glassBorder,
                    ),
                  ),
                  child: Text(
                    'S',
                    style: TextStyle(
                      color: state.solo ? Colors.black : ImmersaColors.textMuted,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Main Vertical Fader
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // LED Peak Meter bar
                Container(
                  width: 6,
                  margin: const EdgeInsets.only(right: 8.0),
                  decoration: BoxDecoration(
                    color: ImmersaColors.surfaceHighlight,
                    borderRadius: BorderRadius.circular(3.0),
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: state.muted ? 0.0 : (state.volume * 140.0).clamp(0.0, 180.0),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            ImmersaColors.neonEmerald,
                            ImmersaColors.sunsetGold,
                            if (state.volume > 1.0) ImmersaColors.roseMagenta,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(3.0),
                      ),
                    ),
                  ),
                ),

                // Volume Slider
                RotatedBox(
                  quarterTurns: 3,
                  child: SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: color,
                      inactiveTrackColor: ImmersaColors.surfaceElevated,
                      thumbColor: Colors.white,
                      overlayColor: color.withOpacity(0.25),
                      trackHeight: 6.0,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8.0),
                    ),
                    child: Slider(
                      value: state.volume,
                      min: 0.0,
                      max: 1.5,
                      onChanged: onVolumeChanged,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Percentage readout
          Text(
            '$volPct%',
            style: TextStyle(
              color: state.muted ? ImmersaColors.textMuted : color,
              fontWeight: FontWeight.bold,
              fontSize: 13,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 10),

          // Stereo Pan Slider (L <-> R)
          Row(
            children: [
              const Text('L', style: TextStyle(color: ImmersaColors.textMuted, fontSize: 10)),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: color.withOpacity(0.8),
                    inactiveTrackColor: ImmersaColors.surfaceElevated,
                    thumbColor: color,
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4.0),
                  ),
                  child: Slider(
                    value: state.pan,
                    min: -1.0,
                    max: 1.0,
                    onChanged: onPanChanged,
                  ),
                ),
              ),
              const Text('R', style: TextStyle(color: ImmersaColors.textMuted, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}
