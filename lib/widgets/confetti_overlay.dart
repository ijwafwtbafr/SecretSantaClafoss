import 'dart:math';
import 'package:material_ui/material_ui.dart';

class ConfettiOverlay extends StatefulWidget {
  final int particleCount;
  final Duration duration;

  const ConfettiOverlay({
    super.key,
    this.particleCount = 120,
    this.duration = const Duration(seconds: 6),
  });

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;
  final _random = Random();

  static const _colors = <Color>[
    Color(0xFFB71C1C),
    Color(0xFF1B5E20),
    Color(0xFFC9A227),
    Color(0xFFFFFFFF),
    Color(0xFFFF6F00),
  ];

  @override
  void initState() {
    super.initState();
    _particles = List.generate(
      widget.particleCount,
          (_) => _Particle.random(_random, _colors),
    );
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward().whenComplete(() {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isCompleted) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _Particle {
  /// posizione orizzontale iniziale (0..1)
  final double startX;
  /// offset verticale iniziale, negativo per partire sopra lo schermo
  final double startY;
  /// velocità verticale (1 = scende dell'altezza schermo in 1 unità di progress)
  final double fallSpeed;
  /// ampiezza dell'oscillazione orizzontale (frazione di larghezza)
  final double swayAmplitude;
  /// frequenza dell'oscillazione (radianti per unità di progress)
  final double swayFrequency;
  /// fase iniziale dell'oscillazione (radianti)
  final double swayPhase;
  /// deriva orizzontale netta (frazione di larghezza per unità di progress)
  final double drift;
  /// variazione verticale "flutter" (ampiezza frazione di altezza)
  final double flutterAmplitude;
  /// frequenza del flutter
  final double flutterFrequency;
  final double size;
  final double rotationSpeed;
  final Color color;

  _Particle({
    required this.startX,
    required this.startY,
    required this.fallSpeed,
    required this.swayAmplitude,
    required this.swayFrequency,
    required this.swayPhase,
    required this.drift,
    required this.flutterAmplitude,
    required this.flutterFrequency,
    required this.size,
    required this.rotationSpeed,
    required this.color,
  });

  factory _Particle.random(Random r, List<Color> colors) {
    // Velocità di caduta: da 0.9 a 1.6. Con duration = 6s, la particella
    // più lenta percorre 0.9 * altezza schermo in 1 unità di progress.
    // La più veloce ne percorre 1.6, quindi esce prima.
    final fallSpeed = 0.9 + r.nextDouble() * 0.7;
    return _Particle(
      startX: r.nextDouble(),
      startY: -(r.nextDouble() * 0.4 + 0.05), // -0.05 .. -0.45
      fallSpeed: fallSpeed,
      swayAmplitude: 0.02 + r.nextDouble() * 0.05,
      swayFrequency: 3.0 + r.nextDouble() * 4.0,
      swayPhase: r.nextDouble() * 2 * pi,
      drift: (r.nextDouble() - 0.5) * 0.15,
      flutterAmplitude: 0.01 + r.nextDouble() * 0.02,
      flutterFrequency: 6.0 + r.nextDouble() * 6.0,
      size: 4 + r.nextDouble() * 6,
      rotationSpeed: (r.nextDouble() - 0.5) * 10,
      color: colors[r.nextInt(colors.length)],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Sfumatura negli ultimi 15% dell'animazione
    final fade = progress < 0.85
        ? 1.0
        : (1.0 - (progress - 0.85) / 0.15).clamp(0.0, 1.0);

    for (final p in particles) {
      // Tempo effettivo per questa particella
      final t = progress;

      // Caduta verticale lineare + flutter sinusoidale
      final flutter = sin(t * p.flutterFrequency + p.swayPhase) * p.flutterAmplitude;
      final y = (p.startY + t * p.fallSpeed + flutter) * size.height;

      // Oscillazione orizzontale + deriva netta
      final sway = sin(t * p.swayFrequency + p.swayPhase) * p.swayAmplitude;
      final x = (p.startX + sway + t * p.drift) * size.width;

      // Scarta se fuori schermo (sopra o sotto)
      if (y < -40 || y > size.height + 40) continue;
      if (x < -40 || x > size.width + 40) continue;

      final rotation = t * p.rotationSpeed + p.swayPhase;

      paint.color = p.color.withOpacity(fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: p.size,
          height: p.size * 0.6,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}