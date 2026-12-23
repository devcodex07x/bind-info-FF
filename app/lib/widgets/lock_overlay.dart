import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/remote_config.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/* ==========================================================================
   lock screen — shown the instant the admin flips maintenance on.
   Appears/disappears in real time (RemoteConfig polls every 5s), no app
   restart required.  Animated: breathing padlock, pulse ring, fade-in card.
   ========================================================================== */

class LockOverlay extends StatefulWidget {
  const LockOverlay({super.key});

  @override
  State<LockOverlay> createState() => _LockOverlayState();
}

class _LockOverlayState extends State<LockOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();

  late final AnimationController _breathe = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _enter.dispose();
    _breathe.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = RemoteConfig.instance;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_enter, _breathe, _spin]),
      builder: (BuildContext context, Widget? _) {
        final eased = Curves.easeOutCubic.transform(_enter.value);
        return Opacity(
          opacity: eased,
          child: Container(
            // full-screen barrier over everything
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  const Color(0xFF060912).withOpacity(0.97),
                  const Color(0xFF0A0E1C).withOpacity(0.97),
                ],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: Transform.translate(
                  offset: Offset(0, 26 * (1 - eased)),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: GlassCard(
                      strong: true,
                      radius: 26,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 26, vertical: 34),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _padlock(),
                          const SizedBox(height: 22),
                          const Text(
                            'LOCKED',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 4,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            cfg.lockMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.55,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: AppColors.cyan,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Text(
                                'Checking with the server…',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.cyan.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'This screen lifts automatically the moment '
                            'the administrator unlocks.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: AppColors.muted.withOpacity(0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _padlock() {
    final glow = 0.55 + 0.45 * _breathe.value;
    final ringScale = 1.0 + 0.06 * math.sin(_breathe.value * math.pi);
    return SizedBox(
      width: 108,
      height: 108,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // rotating outer ring
          Transform.rotate(
            angle: _spin.value * 2 * math.pi,
            child: CustomPaint(
              size: const Size(108, 108),
              painter: _RingPainter(opacity: glow),
            ),
          ),
          // breathing core
          Transform.scale(
            scale: ringScale,
            child: Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: AppColors.warn.withOpacity(0.14 + 0.08 * glow),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.warn.withOpacity(0.45 + 0.3 * glow),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.warn.withOpacity(0.25 * glow),
                    blurRadius: 26,
                  ),
                ],
              ),
              child: const Icon(Icons.lock_outline,
                  size: 30, color: AppColors.warn),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double opacity;

  _RingPainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.46;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.warn.withOpacity(0.75 * opacity),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.75,
      math.pi * 0.6,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.cyan.withOpacity(0.6 * opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.opacity != opacity;
}
