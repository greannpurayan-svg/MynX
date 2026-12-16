import '../constants.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../themes.dart';
import 'dart:async';

// ─────────────────────────────────────────────
//  SPLASH SCREEN
// ─────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen();
  @override
  State<SplashScreen> createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl, _pulseCtrl, _particleCtrl;
  late Animation<double> _logoFade, _logoScale, _pulse;
  Timer? _startTimer;

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _logoFade = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut);
    _logoScale = Tween<double>(begin: 0.7, end: 1.0)
        .animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);

    _particleCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 8))
          ..repeat();

    _startTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _logoCtrl.forward();
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _logoCtrl.dispose();
    _pulseCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      body: Stack(children: [
        AnimatedBuilder(
          animation: _particleCtrl,
          builder: (_, __) => CustomPaint(
              painter: ParticlePainter(_particleCtrl.value),
              size: Size.infinite),
        ),
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) => Center(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  kRebel.withValues(alpha: 0.08 + _pulse.value * 0.06),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
        ),
        Center(
          child: FadeTransition(
            opacity: _logoFade,
            child: ScaleTransition(
              scale: _logoScale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Text(
                      "🌙",
                      style: TextStyle(
                        fontSize: 48,
                        shadows: [
                          Shadow(
                              color: kRebelLight.withValues(
                                  alpha: 0.3 + _pulse.value * 0.4),
                              blurRadius: 30),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                          fontSize: 68,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                          shadows: [Shadow(color: kGold, blurRadius: 40)]),
                      children: [
                        TextSpan(
                            text: "Myn", style: TextStyle(color: kGoldLight)),
                        TextSpan(
                            text: "X",
                            style: TextStyle(color: kRebelLight, shadows: [
                              Shadow(color: kRebel, blurRadius: 30)
                            ])),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "WHERE MISCHIEF BEGINS",
                    style: TextStyle(
                        color: kRebelLight,
                        fontSize: 11,
                        letterSpacing: 5,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 32),
                  _ShimmerBar(),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  SHIMMER BAR
// ─────────────────────────────────────────────
class _ShimmerBar extends StatefulWidget {
  @override
  State<_ShimmerBar> createState() => _ShimmerBarState();
}

class _ShimmerBarState extends State<_ShimmerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        return Container(
          width: 160,
          height: 2,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(1),
            color: Colors.white.withValues(alpha: 0.06),
          ),
          child: FractionallySizedBox(
            widthFactor: 0.4,
            alignment: Alignment(_c.value * 2 - 1, 0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1),
                gradient: const LinearGradient(
                  colors: [Colors.transparent, kGoldLight, Colors.transparent],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  PARTICLE PAINTER
// ─────────────────────────────────────────────
class ParticlePainter extends CustomPainter {
  final double progress;
  static final _rng = Random(42); // fixed seed = same stars every frame

  static final List<_Particle> _particles = List.generate(60, (_) {
    return _Particle(
      x: _rng.nextDouble(),
      y: _rng.nextDouble(),
      radius: _rng.nextDouble() * 1.8 + 0.4,
      speed: _rng.nextDouble() * 0.003 + 0.001,
      opacity: _rng.nextDouble() * 0.5 + 0.1,
      twinkleOffset: _rng.nextDouble(),
    );
  });

  ParticlePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _particles) {
      // slowly drift upward, wrap around
      final dy = (p.y - p.speed * progress * 80) % 1.0;
      final y = dy < 0 ? dy + 1.0 : dy;

      // twinkle: opacity pulses per particle
      final twinkle = (sin((progress + p.twinkleOffset) * pi * 6) + 1) / 2;
      final alpha = (p.opacity * (0.5 + twinkle * 0.5)).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = kGoldLight.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);

      canvas.drawCircle(
        Offset(p.x * size.width, y * size.height),
        p.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(ParticlePainter old) => old.progress != progress;
}

class _Particle {
  final double x, y, radius, speed, opacity, twinkleOffset;
  const _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.opacity,
    required this.twinkleOffset,
  });
}
