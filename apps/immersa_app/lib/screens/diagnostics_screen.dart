import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/stem_model.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';

class DiagnosticsScreen extends StatelessWidget {
  const DiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final telem = player.engineTelemetry;
    final isNative = player.isNativeDspEngineActive;

    final sampleRate = telem['sample_rate'] ?? 44100;
    final channels = telem['channels'] ?? 2;
    final bufferSize = telem['buffer_size'] ?? 512;
    final outputDevice = telem['output_device'] ?? (isNative ? 'Native Hardware DAC' : 'Platform Audio Track');
    final dspActive = telem['dsp_active'] ?? (!player.dspState.hifiMode);
    final eqActive = telem['eq_active'] ?? (!player.dspState.hifiMode);
    final isSeparated = telem['is_separated'] ?? player.stemState.isSeparated;
    final isVocalOnly = telem['is_vocal_only'] ?? (player.stemState.channels[StemIndex.vocals]?.solo == true);
    final isInstrumentalOnly = telem['is_instrumental_only'] ?? (player.stemState.channels[StemIndex.vocals]?.muted == true);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AUDIO DIAGNOSTICS & DSP TEST',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Telemetry HUD
            GlassCard(
              borderRadius: 16.0,
              padding: const EdgeInsets.all(14.0),
              borderColor: isNative ? ImmersaColors.neonEmerald.withOpacity(0.5) : ImmersaColors.roseMagenta.withOpacity(0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.monitor_heart, color: ImmersaColors.neonEmerald, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'IMMERSA ENGINE TELEMETRY',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              color: ImmersaColors.textPrimary,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
                        decoration: BoxDecoration(
                          color: isNative ? ImmersaColors.neonEmerald.withOpacity(0.2) : Colors.amber.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(
                            color: isNative ? ImmersaColors.neonEmerald : Colors.amber,
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          isNative ? 'RUST DSP ACTIVE' : 'FALLBACK MODE',
                          style: TextStyle(
                            color: isNative ? ImmersaColors.neonEmerald : Colors.amber,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: ImmersaColors.glassBorder),
                  const SizedBox(height: 12),

                  _TelemetryRow(label: 'Sample Rate', value: '$sampleRate Hz'),
                  _TelemetryRow(label: 'Channel Layout', value: '$channels Channels (Stereo)'),
                  _TelemetryRow(label: 'Hardware Buffer', value: '$bufferSize Frames (Low-Latency)'),
                  _TelemetryRow(label: 'Output Device', value: outputDevice.toString()),
                  _TelemetryRow(label: 'DSP Pipeline', value: dspActive ? 'ACTIVE' : 'BYPASS (HI-FI)'),
                  _TelemetryRow(label: '10-Band EQ', value: eqActive ? player.dspState.eqPreset.label : 'DISABLED'),
                  _TelemetryRow(label: 'Spatial 8D Mode', value: player.spatialState.mode.name.toUpperCase()),
                  _TelemetryRow(
                    label: 'Stem Processing',
                    value: isSeparated
                        ? '4-CHANNEL ISOLATED'
                        : (isVocalOnly
                            ? 'VOCAL ONLY (ACAPELLA)'
                            : (isInstrumentalOnly ? 'KARAOKE (INSTRUMENTAL)' : 'FULL MIX')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. Real-Time Hardware Signal Generators (Manual Audio Tests)
            const Text(
              'DSP HARDWARE TEST SIGNALS',
              style: TextStyle(
                color: ImmersaColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Generate internal synthetic test waveforms directly in the DSP pipeline to verify EQ, Bass, Treble, Limiter, and 8D spatial processing.',
              style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 12),

            // Test Signal Buttons Grid
            Row(
              children: [
                Expanded(
                  child: _TestSignalButton(
                    title: 'Bass Sine (80 Hz)',
                    subtitle: 'Test Bass Enhancer & Low EQ',
                    icon: Icons.speaker,
                    color: ImmersaColors.sunsetGold,
                    onTap: () => player.generateTestTone(0, 80.0, 15.0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TestSignalButton(
                    title: 'Mid Sine (1 kHz)',
                    subtitle: 'Test Vocal Band & Acapella',
                    icon: Icons.record_voice_over,
                    color: ImmersaColors.roseMagenta,
                    onTap: () => player.generateTestTone(0, 1000.0, 15.0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _TestSignalButton(
                    title: 'Treble Sine (8 kHz)',
                    subtitle: 'Test High Air & Treble Exciter',
                    icon: Icons.graphic_eq,
                    color: ImmersaColors.neonCyan,
                    onTap: () => player.generateTestTone(0, 8000.0, 15.0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TestSignalButton(
                    title: 'Stereo Sweep (L→R)',
                    subtitle: 'Test Stereo Width & HRTF',
                    icon: Icons.spatial_audio,
                    color: ImmersaColors.neonPurple,
                    onTap: () => player.generateTestTone(1, 440.0, 10.0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _TestSignalButton(
                    title: '3-Tone Chord',
                    subtitle: '80Hz + 1kHz + 8kHz EQ Test',
                    icon: Icons.music_note,
                    color: ImmersaColors.neonEmerald,
                    onTap: () => player.generateTestTone(2, 440.0, 15.0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TestSignalButton(
                    title: 'Overdrive (+6 dB)',
                    subtitle: 'Test Limiter Soft-Clipping',
                    icon: Icons.security,
                    color: Colors.redAccent,
                    onTap: () => player.generateTestTone(3, 440.0, 10.0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Stop Test Signal Button
            if (player.isPlaying)
              Center(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ImmersaColors.surfaceElevated,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: ImmersaColors.roseMagenta),
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                  ),
                  icon: const Icon(Icons.stop, color: ImmersaColors.roseMagenta),
                  label: const Text('Stop Test Tone', style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: player.stop,
                ),
              ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _TelemetryRow extends StatelessWidget {
  final String label;
  final String value;

  const _TelemetryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 11.5),
          ),
          Text(
            value,
            style: const TextStyle(
              color: ImmersaColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TestSignalButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _TestSignalButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: ImmersaColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: ImmersaColors.textSecondary, fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }
}
