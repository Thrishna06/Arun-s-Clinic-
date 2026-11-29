import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Dr. Arun's Clinic App Logo.
/// Designed with the Google Antigravity aesthetic:
/// Deep cosmic medical gradient (Cyan to Sapphire/Navy), floating dimensional 3D Caduceus ring,
/// luminous neon glass prism lighting, glowing energy aura, and pediatric cross emblem.
class AppLogo extends StatelessWidget {
  final double size;
  final double borderRadius;
  final bool showShadow;

  const AppLogo({
    super.key,
    this.size = 48,
    this.borderRadius = 12,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF071426),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
                  blurRadius: size * 0.30,
                  spreadRadius: 1,
                  offset: Offset(0, size * 0.08),
                ),
                BoxShadow(
                  color: const Color(0xFF0D47A1).withValues(alpha: 0.35),
                  blurRadius: size * 0.20,
                  offset: Offset(0, size * 0.04),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: CustomPaint(
          size: Size(size, size),
          painter: AntigravityClinicLogoPainter(),
        ),
      ),
    );
  }
}

/// CustomPainter delivering Antigravity 3D geometric elegance for Dr. Arun's Clinic.
class AntigravityClinicLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = w / 100.0;
    final center = Offset(w / 2, h / 2);

    // 1. Antigravity Deep Radial Nebula Canvas (Cosmic Navy to Deep Teal)
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.2, -0.3),
        radius: 1.15,
        colors: [
          Color(0xFF003859),
          Color(0xFF08182B),
          Color(0xFF020B14),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Glowing Antigravity Orbital Rings (Cyan Neon Glass)
    final orbit1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * s
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF00F0FF),
          Color(0xFF7000FF),
          Color(0xFF00E5FF),
          Color(0xFF00F0FF),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 40 * s));

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 5.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 78 * s, height: 42 * s),
      orbit1,
    );
    canvas.restore();

    // Secondary subtle cross orbital
    final orbit2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.35);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.pi / 3.8);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 72 * s, height: 36 * s),
      orbit2,
    );
    canvas.restore();

    // 3. Central Luminous Core Glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00E5FF).withValues(alpha: 0.45),
          const Color(0xFF0091EA).withValues(alpha: 0.15),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 32 * s));
    canvas.drawCircle(center, 32 * s, glowPaint);

    // 4. Dimensional Antigravity Hexagonal / Diamond Shield
    final shieldPath = Path();
    shieldPath.moveTo(50 * s, 18 * s);
    shieldPath.lineTo(76 * s, 32 * s);
    shieldPath.lineTo(76 * s, 66 * s);
    shieldPath.lineTo(50 * s, 84 * s);
    shieldPath.lineTo(24 * s, 66 * s);
    shieldPath.lineTo(24 * s, 32 * s);
    shieldPath.close();

    final shieldFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x33FFFFFF),
          Color(0x0500E5FF),
          Color(0x1A0D47A1),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(shieldPath, shieldFill);

    final shieldBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * s
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF00F0FF),
          Color(0xFF2979FF),
          Color(0x4400E5FF),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(shieldPath, shieldBorder);

    // 5. Stylized 3D Medical Caduceus Staff & Wings (Modern Chrome / Cyan)
    // Left Wing
    final leftWing = Path()
      ..moveTo(48 * s, 34 * s)
      ..cubicTo(36 * s, 26 * s, 26 * s, 30 * s, 30 * s, 42 * s)
      ..cubicTo(36 * s, 44 * s, 44 * s, 42 * s, 48 * s, 46 * s)
      ..close();
    final wingGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFFFFF), Color(0xFF80D8FF)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(leftWing, Paint()..shader = wingGradient);

    // Right Wing
    final rightWing = Path()
      ..moveTo(52 * s, 34 * s)
      ..cubicTo(64 * s, 26 * s, 74 * s, 30 * s, 70 * s, 42 * s)
      ..cubicTo(64 * s, 44 * s, 56 * s, 42 * s, 52 * s, 46 * s)
      ..close();
    canvas.drawPath(rightWing, Paint()..shader = wingGradient);

    // Central Caduceus Staff (Chrome beam)
    final staffPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFF00E5FF)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..strokeWidth = 3.6 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(50 * s, 26 * s), Offset(50 * s, 76 * s), staffPaint);

    // Golden Caduceus Top Orb
    final orbPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        colors: [Color(0xFFFFF9C4), Color(0xFFFFB300), Color(0xFFE65100)],
      ).createShader(Rect.fromCircle(center: Offset(50 * s, 24 * s), radius: 5 * s));
    canvas.drawCircle(Offset(50 * s, 24 * s), 4.6 * s, orbPaint);

    // Entwined Antigravity Energy Ribbons
    final ribbonPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFF00E5FF), Color(0xFF7C4DFF), Color(0xFF00E5FF)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final ribbonPath = Path();
    ribbonPath.moveTo(42 * s, 42 * s);
    ribbonPath.cubicTo(60 * s, 46 * s, 60 * s, 56 * s, 42 * s, 60 * s);
    ribbonPath.cubicTo(60 * s, 64 * s, 60 * s, 74 * s, 50 * s, 76 * s);
    canvas.drawPath(ribbonPath, ribbonPaint);

    // 6. 3D Beveled Medical Cross (Pediatric Emblem) at bottom center
    final crossPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFF5252), Color(0xFFD50000)],
      ).createShader(Rect.fromLTWH(42 * s, 58 * s, 16 * s, 16 * s));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(47.5 * s, 57 * s, 5 * s, 17 * s),
        Radius.circular(1.8 * s),
      ),
      crossPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(41.5 * s, 63 * s, 17 * s, 5 * s),
        Radius.circular(1.8 * s),
      ),
      crossPaint,
    );

    // Cross specular reflection highlight
    final specPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(45 * s, 64.5 * s), 1.2 * s, specPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
