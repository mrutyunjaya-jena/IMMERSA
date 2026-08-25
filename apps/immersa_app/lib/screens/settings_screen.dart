import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../theme/immersa_theme.dart';
import '../widgets/glass_card.dart';
import 'diagnostics_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedDevice = 'Default System Audio (High-Res Direct)';
  int _selectedSampleRate = 44100;
  int _selectedBufferSize = 512;
  String _aiBackend = 'Native Fast Spectral Tensor Engine';

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.settings_suggest_outlined, color: ImmersaColors.neonCyan, size: 22),
            SizedBox(width: 10),
            Text(
              'SETTINGS & HARDWARE',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        children: [
          // 1. Audio Output Hardware Settings
          const Text(
            'AUDIO HARDWARE & DEVICE',
            style: TextStyle(
              color: ImmersaColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),

          GlassCard(
            borderRadius: 14.0,
            child: Column(
              children: [
                _buildDropdownRow(
                  title: 'Audio Output Device',
                  subtitle: 'Select active physical DAC or sound interface',
                  value: _selectedDevice,
                  items: const [
                    'Default System Audio (High-Res Direct)',
                    'OpenSL ES / AAudio Native',
                    'Direct DAC Output',
                  ],
                  onChanged: (val) => setState(() => _selectedDevice = val!),
                ),
                const Divider(color: ImmersaColors.glassBorder),
                _buildDropdownRow(
                  title: 'Output Sample Rate',
                  subtitle: 'Internal audio pipeline processing rate',
                  value: '$_selectedSampleRate Hz',
                  items: const [
                    '44100 Hz',
                    '48000 Hz',
                    '96000 Hz (Hi-Res Studio)',
                    '192000 Hz (Ultra Hi-Res)',
                  ],
                  onChanged: (val) {
                    final sr = int.parse(val!.split(' ')[0]);
                    setState(() => _selectedSampleRate = sr);
                  },
                ),
                const Divider(color: ImmersaColors.glassBorder),
                _buildDropdownRow(
                  title: 'Buffer Size & Latency',
                  subtitle: 'Lower buffer reduces latency; higher buffer prevents underruns',
                  value: '$_selectedBufferSize samples',
                  items: const [
                    '128 samples (Ultra-low ~2.9ms)',
                    '256 samples (Low ~5.8ms)',
                    '512 samples (Standard)',
                    '1024 samples (Safe)',
                  ],
                  onChanged: (val) {
                    final size = int.parse(val!.split(' ')[0]);
                    setState(() => _selectedBufferSize = size);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. DSP & Hi-Fi Mode Policy
          const Text(
            'HI-FI & DSP DEFAULTS',
            style: TextStyle(
              color: ImmersaColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),

          GlassCard(
            borderRadius: 14.0,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Bit-Perfect Hi-Fi Mode', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: const Text('Bypass all equalizers, spatializers, and gain scaling for uncolored bit-perfect playback', style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 11)),
                  value: player.dspState.hifiMode,
                  activeColor: ImmersaColors.sunsetGold,
                  onChanged: (val) => player.setHifiMode(val),
                ),
                const Divider(color: ImmersaColors.glassBorder),
                SwitchListTile(
                  title: const Text('Master Peak Limiter & Soft-Clipper', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: const Text('Prevents harsh digital overs and clipping distortion during heavy EQ/spatial boosts', style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 11)),
                  value: player.dspState.limiterEnabled,
                  activeColor: ImmersaColors.neonEmerald,
                  onChanged: (val) => player.setLimiter(val, player.dspState.limiterCeilingDb),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 3. AI Source Separation Inference Settings
          const Text(
            'AI SOURCE SEPARATION INFERENCE',
            style: TextStyle(
              color: ImmersaColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),

          GlassCard(
            borderRadius: 14.0,
            child: Column(
              children: [
                _buildDropdownRow(
                  title: 'Inference Engine Backend',
                  subtitle: 'Modular AI architecture for stem separation',
                  value: _aiBackend,
                  items: const [
                    'Native Fast Spectral Tensor Engine',
                    'ONNX Runtime (Demucs / MDX-Net Modular Loader)',
                  ],
                  onChanged: (val) => setState(() => _aiBackend = val!),
                ),
                const Divider(color: ImmersaColors.glassBorder),
                const ListTile(
                  title: Text('Local Privacy Guarantee', style: TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: Text('100% Offline processing. No audio files or library data are ever transmitted to any remote server.', style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 11)),
                  trailing: Icon(Icons.shield_outlined, color: ImmersaColors.neonEmerald),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 4. Keyboard Shortcuts Quick Reference
          const Text(
            'KEYBOARD & MEDIA CONTROLS',
            style: TextStyle(
              color: ImmersaColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),

          GlassCard(
            borderRadius: 14.0,
            child: Column(
              children: [
                _buildShortcutRow('Space', 'Play / Pause'),
                _buildShortcutRow('Ctrl + Right / Left', 'Next / Previous Track'),
                _buildShortcutRow('Ctrl + Up / Down', 'Volume Up / Down'),
                _buildShortcutRow('M', 'Mute / Unmute'),
                _buildShortcutRow('H', 'Toggle Hi-Fi Bit-Perfect Mode'),
                _buildShortcutRow('8', 'Toggle 8D Audio Dynamic Orbit'),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 5. Diagnostics & DSP Audio Test Console
          GlassCard(
            borderRadius: 14.0,
            borderColor: ImmersaColors.neonEmerald.withOpacity(0.4),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DiagnosticsScreen()),
              );
            },
            child: const Row(
              children: [
                Icon(Icons.monitor_heart, color: ImmersaColors.neonEmerald, size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Audio Diagnostics & DSP Test Bench',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: ImmersaColors.textPrimary),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Telemetry HUD, buffer latency, and hardware test signal generator',
                        style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: ImmersaColors.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 6. About IMMERSA
          GlassCard(
            borderRadius: 14.0,
            borderColor: ImmersaColors.neonCyan.withOpacity(0.3),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'IMMERSA v1.0.0 (Production Release)',
                  style: TextStyle(color: ImmersaColors.neonCyan, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                SizedBox(height: 4),
                Text(
                  'Built with Rust Core Engine, Symphonia Media Decoders, Lock-Free DSP Pipeline, HRTF 8D Spatial Audio, and Flutter Adaptive UI.',
                  style: TextStyle(color: ImmersaColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildDropdownRow({
    required String title,
    required String subtitle,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: ImmersaColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: ImmersaColors.textMuted, fontSize: 10.5)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            decoration: BoxDecoration(
              color: ImmersaColors.surfaceElevated,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: ImmersaColors.glassBorder),
            ),
            child: DropdownButton<String>(
              isExpanded: true,
              value: items.contains(value) ? value : items.first,
              dropdownColor: ImmersaColors.surfaceElevated,
              underline: const SizedBox(),
              items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 12, color: ImmersaColors.textPrimary)))).toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutRow(String keyComb, String action) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
            decoration: BoxDecoration(
              color: ImmersaColors.surfaceElevated,
              borderRadius: BorderRadius.circular(6.0),
              border: Border.all(color: ImmersaColors.glassBorder),
            ),
            child: Text(keyComb, style: const TextStyle(color: ImmersaColors.neonCyan, fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.bold)),
          ),
          Text(action, style: const TextStyle(color: ImmersaColors.textPrimary, fontSize: 11)),
        ],
      ),
    );
  }
}
