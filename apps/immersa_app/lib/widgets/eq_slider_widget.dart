import 'package:flutter/material.dart';
import '../theme/immersa_theme.dart';

class EqSliderWidget extends StatelessWidget {
  final String label;
  final double gainDb; // -24.0 to +24.0 dB
  final ValueChanged<double> onChanged;
  final Color accentColor;

  const EqSliderWidget({
    super.key,
    required this.label,
    required this.gainDb,
    required this.onChanged,
    this.accentColor = ImmersaColors.neonCyan,
  });

  @override
  Widget build(BuildContext context) {
    final gainText = gainDb >= 0
        ? '+${gainDb.toStringAsFixed(1)}'
        : gainDb.toStringAsFixed(1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Gain Readout badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
          decoration: BoxDecoration(
            color: gainDb != 0 ? accentColor.withOpacity(0.15) : ImmersaColors.surfaceElevated,
            borderRadius: BorderRadius.circular(4.0),
            border: Border.all(
              color: gainDb != 0 ? accentColor.withOpacity(0.5) : Colors.transparent,
              width: 1.0,
            ),
          ),
          child: Text(
            '$gainText dB',
            style: TextStyle(
              color: gainDb != 0 ? accentColor : ImmersaColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
        const SizedBox(height: 8.0),

        // Vertical Slider Track
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: SliderTheme(
              data: SliderThemeData(
                activeTrackColor: accentColor,
                inactiveTrackColor: ImmersaColors.surfaceElevated,
                thumbColor: Colors.white,
                overlayColor: accentColor.withOpacity(0.2),
                trackHeight: 4.0,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.0),
              ),
              child: Slider(
                value: gainDb,
                min: -24.0,
                max: 24.0,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8.0),

        // 0 dB center indicator dot
        GestureDetector(
          onDoubleTap: () => onChanged(0.0),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: gainDb.abs() < 0.2 ? accentColor : ImmersaColors.textMuted.withOpacity(0.4),
            ),
          ),
        ),
        const SizedBox(height: 8.0),

        // Frequency Label
        Text(
          label,
          style: const TextStyle(
            color: ImmersaColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
