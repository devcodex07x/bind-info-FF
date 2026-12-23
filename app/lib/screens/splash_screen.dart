import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/status.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import 'shell_screen.dart';

/* ==========================================================================
   opening animation — hexagon mark spins in, server is probed, then the
   shell fades up. No WebView, no browser: straight into the native UI.
   ========================================================================== */

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  String _state = App.hasServer ? 'Connecting to server…' : 'Starting…';
  Color _stateColor = AppColors.muted;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await Future<void>.delayed(const Duration(milliseconds: 1600));

    if (App.hasServer) {
      final r = await App.api.ping();
      if (!mounted) return;
      setState(() {
        if (r.ok) {
          _state = 'Connected · ${App.hostLabel} · ${r.ms} ms';
          _stateColor = AppColors.ok;
        } else {
          _state = 'Server unreachable — check the URL in settings';
          _stateColor = AppColors.warn;
        }
      });
      StatusStore.instance.refresh();
      OwnerStore.instance.load();
      await Future<void>.delayed(const Duration(milliseconds: 600));
    } else {
      setState(() {
        _state = 'No server configured — set it in the menu';
        _stateColor = AppColors.warn;
      });
      await Future<void>.delayed(const Duration(milliseconds: 900));
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(const ShellScreen()));
  }

  @override
  void dispose() {
    _intro.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              const Spacer(flex: 3),
              AnimatedBuilder(
                animation: Listenable.merge(<Listenable>[_intro, _spin]),
                builder: (BuildContext context, Widget? _) {
                  final eased = Curves.easeOutBack
                      .transform(_intro.value.clamp(0.0, 1.0).toDouble());
                  return Transform.scale(
                    scale: 0.7 + 0.3 * eased,
                    child: Opacity(
                      opacity: _intro.value.clamp(0.0, 1.0).toDouble(),
                      child: LogoMark(size: 118, rotation: _spin.value),
                    ),
                  );
                },
              ),
              const SizedBox(height: 26),
              FadeTransition(
                opacity: CurvedAnimation(
                  parent: _intro,
                  curve: const Interval(0.25, 1.0),
                ),
                child: const Column(
                  children: <Widget>[
                    Text(
                      'DC BIND TOOL',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: AppColors.text,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'NATIVE CLIENT · NO WEBVIEW',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 2.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 34),
              // progress line ------------------------------------------
              SizedBox(
                width: 190,
                child: AnimatedBuilder(
                  animation: _intro,
                  builder: (BuildContext context, Widget? _) => Stack(
                    children: <Widget>[
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: _intro.value.clamp(0.0, 1.0).toDouble(),
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: <Color>[AppColors.cyan, AppColors.primary],
                            ),
                            borderRadius: BorderRadius.circular(3),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.6),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Text(
                  _state,
                  key: ValueKey<String>(_state),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _stateColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Spacer(flex: 3),
              const Text(
                'v${App.appVersion} · ${App.packageName}',
                style: TextStyle(fontSize: 11, color: Color(0xFF5C6480)),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------- logo */

class LogoMark extends StatelessWidget {
  final double size;
  final double rotation;

  const LogoMark({super.key, required this.size, this.rotation = 0});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _LogoPainter(rotation),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final double rotation;

  _LogoPainter(this.rotation);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.42;

    // hexagon path
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();

    // glow behind
    final glowRect = Rect.fromCircle(center: c, radius: r * 1.9);
    canvas.drawCircle(
      c,
      r * 1.9,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            AppColors.primary.withOpacity(0.35),
            AppColors.primary.withOpacity(0.0),
          ],
        ).createShader(glowRect),
    );

    // rotating outline
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rotation * 2 * math.pi * 0.6);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          transform: GradientRotation(rotation * 2 * math.pi),
          colors: const <Color>[
            AppColors.cyan,
            AppColors.primary,
            AppColors.magenta,
            AppColors.cyan,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.restore();

    // inner glass
    canvas.drawPath(
      path,
      Paint()..color = Colors.white.withOpacity(0.06),
    );

    // letter
    final tp = TextPainter(
      text: const TextSpan(
        text: 'B',
        style: TextStyle(
          fontSize: 46,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.rotation != rotation;
}
