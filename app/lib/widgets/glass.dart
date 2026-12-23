import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/* ==========================================================================
   shared glass widgets — animated ambient background, cards, buttons, toasts
   ========================================================================== */

/// full-screen backdrop: base gradient + slow moving glows + faint grid
class AmbientBackground extends StatefulWidget {
  final Widget child;

  const AmbientBackground({super.key, required this.child});

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.bg, AppColors.bg2, Color(0xFF080B16)],
            ),
          ),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (BuildContext context, Widget? _) =>
                CustomPaint(painter: AmbientPainter(_c.value)),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class AmbientPainter extends CustomPainter {
  final double t;

  AmbientPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // faint grid -------------------------------------------------------
    final grid = Paint()
      ..color = Colors.white.withOpacity(0.022)
      ..strokeWidth = 1;
    const step = 48.0;
    for (double x = 0; x < w; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grid);
    }
    for (double y = 0; y < h; y += step) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }

    // soft colour glows ------------------------------------------------
    void glow(Color c, double cx, double cy, double r, double o) {
      final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[c.withOpacity(o), c.withOpacity(0.0)],
        ).createShader(rect);
      canvas.drawCircle(Offset(cx, cy), r, paint);
    }

    final a = t * 2 * math.pi;
    glow(
      AppColors.primary,
      w * 0.20 + math.sin(a) * w * 0.05,
      h * 0.14 + math.cos(a * 0.8) * h * 0.03,
      math.max(w, h) * 0.55,
      0.34,
    );
    glow(
      AppColors.cyan,
      w * 0.86 + math.cos(a * 0.7) * w * 0.04,
      h * 0.44 + math.sin(a) * h * 0.04,
      math.max(w, h) * 0.48,
      0.18,
    );
    glow(
      AppColors.magenta,
      w * 0.34 + math.sin(a * 0.9 + 2) * w * 0.06,
      h * 0.88 + math.cos(a) * h * 0.03,
      math.max(w, h) * 0.46,
      0.16,
    );
  }

  @override
  bool shouldRepaint(covariant AmbientPainter old) => old.t != t;
}

/* ------------------------------------------------------------------- cards */

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color? border;
  final bool strong;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.blur = 16,
    this.border,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    final top = strong ? 0.14 : 0.09;
    final bottom = strong ? 0.06 : 0.04;
    // NOTE: no BackdropFilter here on purpose — inside scrollables it can
    // blur the whole screen on many Android GPUs. Same glass look is
    // achieved with a translucent gradient + hairline border + soft shadow.
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withOpacity(top),
            Colors.white.withOpacity(bottom),
          ],
        ),
        border: Border.all(
          color: border ?? Colors.white.withOpacity(0.10),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

/* ----------------------------------------------------------------- buttons */

class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;
  final bool danger;
  final bool expand;

  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.busy = false,
    this.danger = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final colors = danger
        ? const <Color>[Color(0xFFE0466A), Color(0xFFA92A4B)]
        : const <Color>[Color(0xFF7C6CFF), Color(0xFF5B4BE0)];

    final child = Center(
      child: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
    );

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            height: 50,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.16)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;

  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.text,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (icon != null) ...<Widget>[
                          Icon(icon, size: 17, color: AppColors.text),
                          const SizedBox(width: 7),
                        ],
                        Text(
                          label,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------ pieces */

/// premium three-line menu glyph (first line is shorter)
class MenuLines extends StatelessWidget {
  final double size;
  final Color color;

  const MenuLines({super.key, this.size = 22, this.color = AppColors.text});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _line(size),
          const SizedBox(height: 4.5),
          _line(size * 0.72),
          const SizedBox(height: 4.5),
          _line(size * 0.44),
        ],
      ),
    );
  }

  Widget _line(double w) => Container(
        width: w,
        height: 2,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      );
}

class ToneDot extends StatelessWidget {
  final Color color;
  final double size;

  const ToneDot({super.key, required this.color, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withOpacity(0.65), blurRadius: 8),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

Widget fieldLabel(String text, {bool required = false, bool optional = false}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: <Widget>[
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(width: 5),
        if (required)
          const Text('*', style: TextStyle(fontSize: 13, color: AppColors.err))
        else if (optional)
          const Text('optional',
              style: TextStyle(fontSize: 11, color: Color(0xFF6E7690))),
      ],
    ),
  );
}

/* ------------------------------------------------------------------ toasts */

void showToast(
  BuildContext context, {
  required String kind, // ok | err | info
  required String title,
  String? msg,
}) {
  final color = kind == 'err'
      ? AppColors.err
      : kind == 'ok'
          ? AppColors.ok
          : AppColors.cyan;
  final icon = kind == 'err'
      ? Icons.error_outline
      : kind == 'ok'
          ? Icons.check_circle_outline
          : Icons.info_outline;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg == null || msg.isEmpty ? title : '$title — $msg',
                style: const TextStyle(fontSize: 13.5, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
}

Future<void> copyText(BuildContext context, String text, String label) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    showToast(context, kind: 'ok', title: 'Copied', msg: label);
  }
}

/* ------------------------------------------------------------------ routes */

Route<T> fadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 450),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
