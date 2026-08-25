import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/visualizer_model.dart';
import '../theme/immersa_theme.dart';

enum VisualizerStyle {
  spectrumBars,
  fluidWaveform,
  circularGalaxy,
}

class SpectrumVisualizerWidget extends StatefulWidget {
  final VisualizerModel data;
  final VisualizerStyle style;
  final double height;
  final Color primaryColor;
  final Color secondaryColor;
  final bool isPlaying;

  const SpectrumVisualizerWidget({
    super.key,
    required this.data,
    this.style = VisualizerStyle.spectrumBars,
    this.height = 140.0,
    this.primaryColor = ImmersaColors.neonCyan,
    this.secondaryColor = ImmersaColors.neonPurple,
    this.isPlaying = true,
  });

  @override
  State<SpectrumVisualizerWidget> createState() => _SpectrumVisualizerWidgetState();
}

class _SpectrumVisualizerWidgetState extends State<SpectrumVisualizerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  final List<double> _smoothBins = List.filled(64, 0.05);
  final List<double> _peakCaps = List.filled(64, 0.05);
  final List<double> _peakVelocities = List.filled(64, 0.0);
  double _phase = 0.0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _animController.addListener(_onTick);
  }

  void _onTick() {
    _phase += 0.05;

    // Smooth bin interpolation with spring-damping physics
    final rawSpectrum = widget.data.spectrum;
    final numBins = rawSpectrum.length.clamp(16, 64);

    for (int i = 0; i < numBins && i < _smoothBins.length; i++) {
      final target = rawSpectrum[i].clamp(0.04, 1.0);
      
      // Fast attack, smooth decay
      if (target > _smoothBins[i]) {
        _smoothBins[i] += (target - _smoothBins[i]) * 0.45;
      } else {
        _smoothBins[i] += (target - _smoothBins[i]) * 0.12;
      }

      // Peak cap physics (gravity & velocity)
      if (_smoothBins[i] > _peakCaps[i]) {
        _peakCaps[i] = _smoothBins[i];
        _peakVelocities[i] = 0.0;
      } else {
        _peakVelocities[i] += 0.002;
        _peakCaps[i] = (_peakCaps[i] - _peakVelocities[i]).clamp(0.0, 1.0);
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _animController.removeListener(_onTick);
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14.0),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: _VisualizerPainter(
            smoothBins: _smoothBins,
            peakCaps: _peakCaps,
            waveform: widget.data.waveform,
            style: widget.style,
            phase: _phase,
            primaryColor: widget.primaryColor,
            secondaryColor: widget.secondaryColor,
          ),
        ),
      ),
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  final List<double> smoothBins;
  final List<double> peakCaps;
  final List<double> waveform;
  final VisualizerStyle style;
  final double phase;
  final Color primaryColor;
  final Color secondaryColor;

  _VisualizerPainter({
    required this.smoothBins,
    required this.peakCaps,
    required this.waveform,
    required this.style,
    required this.phase,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case VisualizerStyle.spectrumBars:
        _paintSmoothSpectrumBars(canvas, size);
        break;
      case VisualizerStyle.fluidWaveform:
        _paintMultiLayerFluidWaveform(canvas, size);
        break;
      case VisualizerStyle.circularGalaxy:
        _paintCircularGalaxy(canvas, size);
        break;
    }
  }

  void _paintSmoothSpectrumBars(Canvas canvas, Size size) {
    final numBars = (size.width / 8.0).clamp(24, 48).toInt();
    const spacing = 2.5;
    final barWidth = (size.width - ((numBars - 1) * spacing)) / numBars;

    final barShader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        primaryColor,
        secondaryColor,
        ImmersaColors.roseMagenta,
      ],
      stops: const [0.0, 0.65, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final barPaint = Paint()
      ..shader = barShader
      ..style = PaintingStyle.fill;

    final glowPaint = Paint()
      ..shader = barShader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);

    final capPaint = Paint()
      ..color = ImmersaColors.neonEmerald
      ..style = PaintingStyle.fill;

    for (int i = 0; i < numBars; i++) {
      final binIdx = ((i / numBars) * smoothBins.length).toInt().clamp(0, smoothBins.length - 1);
      final val = smoothBins[binIdx].clamp(0.04, 1.0);
      final barHeight = (val * (size.height - 12.0)).clamp(4.0, size.height);
      final x = i * (barWidth + spacing);
      final y = size.height - barHeight;

      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        Radius.circular(barWidth / 2.0),
      );

      // Draw glow under heavy peaks
      if (val > 0.45) {
        canvas.drawRRect(barRect, glowPaint);
      }
      canvas.drawRRect(barRect, barPaint);

      // Peak Cap with Floating Physics
      final capVal = peakCaps[binIdx].clamp(0.05, 1.0);
      final capY = (size.height - (capVal * (size.height - 12.0)) - 4.0).clamp(0.0, size.height - 4.0);
      final capRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, capY, barWidth, 2.5),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(capRect, capPaint);
    }
  }

  void _paintMultiLayerFluidWaveform(Canvas canvas, Size size) {
    final midY = size.height * 0.5;

    // Layer 1: Rose/Magenta background harmonic wave
    _drawCurvedWaveLayer(
      canvas: canvas,
      size: size,
      midY: midY,
      color: ImmersaColors.roseMagenta.withOpacity(0.35),
      amplitudeScale: 0.7,
      speedOffset: phase * 0.8,
      blur: 8.0,
    );

    // Layer 2: Neon Purple mid harmonic wave
    _drawCurvedWaveLayer(
      canvas: canvas,
      size: size,
      midY: midY,
      color: secondaryColor.withOpacity(0.65),
      amplitudeScale: 0.9,
      speedOffset: phase * 1.2 + 1.5,
      blur: 4.0,
    );

    // Layer 3: Neon Cyan primary crisp wave
    _drawCurvedWaveLayer(
      canvas: canvas,
      size: size,
      midY: midY,
      color: primaryColor,
      amplitudeScale: 1.1,
      speedOffset: phase * 1.6 + 3.0,
      blur: 0.0,
      drawFill: true,
    );
  }

  void _drawCurvedWaveLayer({
    required Canvas canvas,
    required Size size,
    required double midY,
    required Color color,
    required double amplitudeScale,
    required double speedOffset,
    required double blur,
    bool drawFill = false,
  }) {
    final path = Path();
    final fillPath = Path();
    final points = <Offset>[];
    const steps = 36;
    final stepX = size.width / steps;

    for (int i = 0; i <= steps; i++) {
      final x = i * stepX;
      final t = i / steps;
      final waveSample = (waveform.isNotEmpty && i < waveform.length)
          ? waveform[i * (waveform.length ~/ steps)]
          : math.sin(t * 8.0 + speedOffset) * 0.5;

      final y = midY + (waveSample * (size.height * 0.4) * amplitudeScale) +
          math.sin(t * 12.0 + speedOffset) * 6.0;
      points.add(Offset(x, y));
    }

    path.moveTo(points[0].dx, points[0].dy);
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final ctrlX = (p0.dx + p1.dx) / 2.0;
      path.cubicTo(ctrlX, p0.dy, ctrlX, p1.dy, p1.dx, p1.dy);
      fillPath.cubicTo(ctrlX, p0.dy, ctrlX, p1.dy, p1.dx, p1.dy);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    if (drawFill) {
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withOpacity(0.35),
            color.withOpacity(0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill;
      canvas.drawPath(fillPath, fillPaint);
    }

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (blur > 0) {
      strokePaint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    }

    canvas.drawPath(path, strokePaint);
  }

  void _paintCircularGalaxy(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final radius = math.min(size.width, size.height) * 0.35;

    // Glowing core
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          primaryColor.withOpacity(0.8),
          secondaryColor.withOpacity(0.3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.7));
    canvas.drawCircle(center, radius * 0.7, corePaint);

    // Orbital frequency spokes
    const numSpokes = 48;
    for (int i = 0; i < numSpokes; i++) {
      final angle = (i / numSpokes) * 2 * math.pi + phase * 0.25;
      final binIdx = ((i / numSpokes) * smoothBins.length).toInt().clamp(0, smoothBins.length - 1);
      final energy = smoothBins[binIdx];
      final spokeLen = (radius * 0.4) + (energy * radius * 0.9);

      final start = Offset(
        center.dx + radius * 0.45 * math.cos(angle),
        center.dy + radius * 0.45 * math.sin(angle),
      );
      final end = Offset(
        center.dx + spokeLen * math.cos(angle),
        center.dy + spokeLen * math.sin(angle),
      );

      final spokePaint = Paint()
        ..color = Color.lerp(primaryColor, secondaryColor, (i / numSpokes))!
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(start, end, spokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter oldDelegate) => true;
}
