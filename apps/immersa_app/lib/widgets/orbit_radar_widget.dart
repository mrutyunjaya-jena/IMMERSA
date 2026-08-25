import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/immersa_theme.dart';

class OrbitRadarWidget extends StatefulWidget {
  final double azimuthDeg; // -180° to +180°
  final double distanceM; // 0.5 to 6.0 m
  final bool isPlaying;
  final bool clockwise;
  final double size;
  final Function(double azimuth, double distance)? onPositionChanged;

  const OrbitRadarWidget({
    super.key,
    required this.azimuthDeg,
    required this.distanceM,
    this.isPlaying = true,
    this.clockwise = true,
    this.size = 280.0,
    this.onPositionChanged,
  });

  @override
  State<OrbitRadarWidget> createState() => _OrbitRadarWidgetState();
}

class _OrbitRadarWidgetState extends State<OrbitRadarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  double _smoothAzimuth = 0.0;
  double _pulsePhase = 0.0;

  @override
  void initState() {
    super.initState();
    _smoothAzimuth = widget.azimuthDeg;
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _anim.addListener(() {
      _pulsePhase += 0.08;
      // Smooth azimuth angle interpolation
      var diff = widget.azimuthDeg - _smoothAzimuth;
      while (diff < -180.0) {
        diff += 360.0;
      }
      while (diff > 180.0) {
        diff -= 360.0;
      }
      _smoothAzimuth += diff * 0.25;

      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: widget.onPositionChanged != null
          ? (details) {
              final box = context.findRenderObject() as RenderBox?;
              if (box != null) {
                final local = box.globalToLocal(details.globalPosition);
                final center = Offset(box.size.width * 0.5, box.size.height * 0.5);
                final dx = local.dx - center.dx;
                final dy = local.dy - center.dy;
                final angleRad = math.atan2(dy, dx);
                final azDeg = (angleRad * 180.0 / math.pi) + 90.0;
                final normDist = (math.sqrt(dx * dx + dy * dy) / (box.size.width * 0.44) * 5.0).clamp(0.5, 6.0);
                widget.onPositionChanged!(azDeg > 180.0 ? azDeg - 360.0 : azDeg, normDist);
              }
            }
          : null,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ImmersaColors.surface.withOpacity(0.95),
          border: Border.all(color: ImmersaColors.neonCyan.withOpacity(0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: ImmersaColors.neonCyanGlow.withOpacity(0.2),
              blurRadius: 32.0,
              spreadRadius: 2.0,
            ),
          ],
        ),
        child: CustomPaint(
          painter: _RadarPainter(
            azimuthDeg: _smoothAzimuth,
            distanceM: widget.distanceM,
            isPlaying: widget.isPlaying,
            clockwise: widget.clockwise,
            pulsePhase: _pulsePhase,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double azimuthDeg;
  final double distanceM;
  final bool isPlaying;
  final bool clockwise;
  final double pulsePhase;

  _RadarPainter({
    required this.azimuthDeg,
    required this.distanceM,
    required this.isPlaying,
    required this.clockwise,
    required this.pulsePhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final maxRadius = size.width * 0.44;

    // 1. Concentric Acoustic Rings with subtle glow
    for (int i = 1; i <= 4; i++) {
      final r = (maxRadius / 4.0) * i;
      final ringPaint = Paint()
        ..color = i == 4 ? ImmersaColors.neonCyan.withOpacity(0.25) : ImmersaColors.glassBorder.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == 4 ? 1.5 : 1.0;
      canvas.drawCircle(center, r, ringPaint);
    }

    // 2. Crosshair grid axes
    final gridPaint = Paint()
      ..color = ImmersaColors.glassBorder.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      gridPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      gridPaint,
    );

    // Direction labels
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    void drawLabel(String text, Offset pos, Color color) {
      textPainter.text = TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.5),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(pos.dx - textPainter.width * 0.5, pos.dy - textPainter.height * 0.5));
    }

    drawLabel('FRONT', Offset(center.dx, center.dy - maxRadius + 14.0), ImmersaColors.neonCyan);
    drawLabel('BACK', Offset(center.dx, center.dy + maxRadius - 14.0), ImmersaColors.textMuted);
    drawLabel('L', Offset(center.dx - maxRadius + 14.0, center.dy), ImmersaColors.neonPurple);
    drawLabel('R', Offset(center.dx + maxRadius - 14.0, center.dy), ImmersaColors.neonPurple);

    // 3. Listener Head Icon (Center Core)
    final headGlow = Paint()
      ..color = ImmersaColors.neonPurple.withOpacity(0.3 + 0.1 * math.sin(pulsePhase))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    canvas.drawCircle(center, 16.0, headGlow);

    final headPaint = Paint()
      ..color = ImmersaColors.surfaceElevated
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 14.0, headPaint);

    final headBorder = Paint()
      ..color = ImmersaColors.neonPurple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, 14.0, headBorder);

    // Nose pointer (Front indicator)
    final nosePath = Path()
      ..moveTo(center.dx - 4.0, center.dy - 12.0)
      ..lineTo(center.dx, center.dy - 18.0)
      ..lineTo(center.dx + 4.0, center.dy - 12.0)
      ..close();
    canvas.drawPath(nosePath, Paint()..color = ImmersaColors.neonPurple);

    // 4. Orbit Trajectory Ring Path
    final orbitRadius = ((distanceM / 5.0) * maxRadius).clamp(maxRadius * 0.25, maxRadius * 0.95);
    final orbitPathPaint = Paint()
      ..color = ImmersaColors.neonCyan.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, orbitRadius, orbitPathPaint);

    // 5. Sound Source Beacon Position
    final rad = (azimuthDeg - 90.0) * (math.pi / 180.0);
    final beaconPos = Offset(
      center.dx + orbitRadius * math.cos(rad),
      center.dy + orbitRadius * math.sin(rad),
    );

    // Dynamic Comet Tail (6 Particle nodes behind beacon)
    const tailCount = 6;
    for (int t = 1; t <= tailCount; t++) {
      final tailSign = clockwise ? -1.0 : 1.0;
      final tailRad = rad + (tailSign * t * 0.08);
      final tailPos = Offset(
        center.dx + orbitRadius * math.cos(tailRad),
        center.dy + orbitRadius * math.sin(tailRad),
      );
      final tailOpacity = (1.0 - (t / (tailCount + 1.0))) * 0.55;
      final tailRadius = (6.5 - (t * 0.8)).clamp(2.0, 6.0);
      final tailPaint = Paint()
        ..color = ImmersaColors.neonCyan.withOpacity(tailOpacity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(tailPos, tailRadius, tailPaint);
    }

    // Glowing Sound Ray to listener
    final rayPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          ImmersaColors.neonCyan.withOpacity(0.6),
          ImmersaColors.neonPurple.withOpacity(0.0),
        ],
      ).createShader(Rect.fromPoints(beaconPos, center))
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(beaconPos, center, rayPaint);

    // Glowing Beacon Glow & Core
    final beaconGlow = Paint()
      ..color = ImmersaColors.neonCyanGlow.withOpacity(0.85)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);
    canvas.drawCircle(beaconPos, 14.0, beaconGlow);

    final beaconCore = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(beaconPos, 6.5, beaconCore);

    final beaconBorder = Paint()
      ..color = ImmersaColors.neonCyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(beaconPos, 7.5, beaconBorder);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => true;
}
