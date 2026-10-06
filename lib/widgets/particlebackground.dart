import 'dart:math';
import 'package:flutter/material.dart';
import '../constants.dart';

// ═══════════════════════════════════════════════════════════
//  PARTICLE BACKGROUND
// ═══════════════════════════════════════════════════════════
class ParticleBackground extends StatefulWidget {
  const ParticleBackground({super.key});
  @override
  State<ParticleBackground> createState() => _ParticleBgState();
}

class _ParticleBgState extends State<ParticleBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 25))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
            painter: ParticlePainter(_c.value), size: Size.infinite),
      );
}

class ParticlePainter extends CustomPainter {
  final double progress;
  final Random _r = Random(42);
  ParticlePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < 50; i++) {
      final x = _r.nextDouble() * size.width;
      final by = _r.nextDouble() * size.height;
      final y = (by + progress * 260) % size.height;
      final r = _r.nextDouble() * 2.0 + 0.3;
      final p = Paint()
        ..color = i % 3 != 0
            ? kGold.withValues(alpha: 0.09)
            : kRebel.withValues(alpha: 0.09);
      canvas.drawCircle(Offset(x, y), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => true;
}
