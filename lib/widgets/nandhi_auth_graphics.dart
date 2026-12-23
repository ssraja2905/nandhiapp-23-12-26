import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const Color _authRed = Color(0xFFE53935);
const Color _authAmber = Color(0xFFFFB300);
const Color _authBlue = Color(0xFF3F6BFF);

/// Drives continuous animations from one ticker (seconds elapsed), so every phase loops without a visible jump.
mixin _SecondsTicker<T extends StatefulWidget> on State<T>, TickerProviderStateMixin<T> {
  final ValueNotifier<double> seconds = ValueNotifier<double>(0);
  Ticker? _ticker;

  void startSecondsTicker() {
    _ticker = createTicker((d) => seconds.value = d.inMicroseconds / 1e6)..start();
  }

  void stopSecondsTicker() {
    _ticker?.dispose();
    seconds.dispose();
  }
}

/// Animated automotive backdrop for login / sign-up:
///  - slowly drifting colour glows (red / amber / blue)
///  - a road in perspective whose lane dashes stream toward the viewer
///  - two turning gear outlines and a few speed streaks
/// Kept low-contrast so the form on top stays perfectly readable.
class NandhiAuthBackdrop extends StatefulWidget {
  final bool isDark;
  const NandhiAuthBackdrop({super.key, required this.isDark});

  @override
  State<NandhiAuthBackdrop> createState() => _NandhiAuthBackdropState();
}

class _NandhiAuthBackdropState extends State<NandhiAuthBackdrop>
    with TickerProviderStateMixin, _SecondsTicker<NandhiAuthBackdrop> {
  @override
  void initState() {
    super.initState();
    startSecondsTicker();
  }

  @override
  void dispose() {
    stopSecondsTicker();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BackdropPainter(seconds, widget.isDark),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final ValueNotifier<double> seconds;
  final bool isDark;

  _BackdropPainter(this.seconds, this.isDark) : super(repaint: seconds);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = seconds.value;
    final drift = (t / 22) % 1;
    final lane = (t / 1.5) % 1;
    final gear = 360 * ((t / 48) % 1);
    final streak = (t / 5.2) % 1;
    final a = 2 * math.pi * drift;

    // 1. base wash
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark ? const [Color(0xFF0B0D12), Color(0xFF14161D)] : const [Color(0xFFFFFBFA), Color(0xFFF1F4F9)],
        ).createShader(Offset.zero & size),
    );

    // 2. drifting glows
    void glow(double cx, double cy, double r, Color c) {
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()..shader = RadialGradient(colors: [c, Colors.transparent]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
      );
    }

    final strong = isDark ? 0.30 : 0.17;
    glow(w * (0.18 + 0.10 * math.sin(a)), h * (0.12 + 0.05 * math.cos(a)), w * 0.80, _authRed.withValues(alpha: strong));
    glow(w * (0.90 + 0.06 * math.cos(a)), h * (0.34 + 0.06 * math.sin(a)), w * 0.62, _authAmber.withValues(alpha: strong * 0.7));
    glow(w * (0.45 + 0.12 * math.sin(a * 0.7)), h * 1.02, w * 0.95, _authBlue.withValues(alpha: strong * 0.75));

    // 3. road with streaming lane dashes
    _drawRoad(canvas, w, h, lane);

    // 4. gears
    _drawGear(canvas, Offset(w * 0.92, h * 0.07), w * 0.20, gear);
    _drawGear(canvas, Offset(w * 0.04, h * 0.60), w * 0.15, -gear * 1.4);

    // 5. speed streaks
    for (var i = 0; i < 4; i++) {
      final phase = (streak + i * 0.25) % 1;
      final y = h * (0.20 + 0.17 * i);
      final x = (-0.3 + 1.6 * phase) * w;
      final rect = Rect.fromLTRB(x - w * 0.22, y - 1, x + w * 0.22, y + 1);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.transparent, _authRed.withValues(alpha: isDark ? 0.28 : 0.16), Colors.transparent],
          ).createShader(rect),
      );
    }
  }

  void _drawRoad(Canvas canvas, double w, double h, double lane) {
    final vx = w / 2;
    final vy = h * 0.74;
    final tarmac = isDark ? const Color(0xFF05060A) : const Color(0xFF1E293B);
    final road = Path()
      ..moveTo(vx - w * 0.015, vy)
      ..lineTo(vx + w * 0.015, vy)
      ..lineTo(w * 1.15, h)
      ..lineTo(-w * 0.15, h)
      ..close();
    canvas.drawPath(
      road,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, tarmac.withValues(alpha: isDark ? 0.55 : 0.07)],
        ).createShader(Rect.fromLTRB(0, vy, w, h)),
    );
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.16 : 0.10)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(vx - w * 0.015, vy), Offset(-w * 0.15, h), edge);
    canvas.drawLine(Offset(vx + w * 0.015, vy), Offset(w * 1.15, h), edge);

    const dashCount = 7;
    for (var i = 0; i < dashCount; i++) {
      final p0 = ((i + lane) / dashCount).clamp(0.0, 1.0);
      final p1 = (p0 + 0.055).clamp(0.0, 1.0);
      final y0 = vy + (h - vy) * p0 * p0;
      final y1 = vy + (h - vy) * p1 * p1;
      final hw0 = w * 0.004 + w * 0.018 * p0 * p0;
      final hw1 = w * 0.004 + w * 0.018 * p1 * p1;
      final dash = Path()
        ..moveTo(vx - hw0, y0)
        ..lineTo(vx + hw0, y0)
        ..lineTo(vx + hw1, y1)
        ..lineTo(vx - hw1, y1)
        ..close();
      canvas.drawPath(dash, Paint()..color = _authAmber.withValues(alpha: (0.10 + 0.40 * p0) * (isDark ? 1.0 : 0.7)));
    }
  }

  void _drawGear(Canvas canvas, Offset c, double r, double deg) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF334155)).withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(deg * math.pi / 180);
    canvas.drawCircle(Offset.zero, r * 0.72, paint);
    canvas.drawCircle(Offset.zero, r * 0.30, paint);
    final teeth = Paint()
      ..color = paint.color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final ang = 2 * math.pi * i / 12;
      canvas.drawLine(
        Offset(math.cos(ang) * r * 0.72, math.sin(ang) * r * 0.72),
        Offset(math.cos(ang) * r, math.sin(ang) * r),
        teeth,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.isDark != isDark;
}

/// Brand logo with a living halo: pulsing glow plus a rotating red-to-amber gradient ring that sweeps around the
/// logo like a headlight beam.
class NandhiAnimatedLogoHalo extends StatefulWidget {
  final bool isDark;
  final double size;
  final Widget child;

  const NandhiAnimatedLogoHalo({super.key, required this.isDark, this.size = 136, required this.child});

  @override
  State<NandhiAnimatedLogoHalo> createState() => _NandhiAnimatedLogoHaloState();
}

class _NandhiAnimatedLogoHaloState extends State<NandhiAnimatedLogoHalo>
    with TickerProviderStateMixin, _SecondsTicker<NandhiAnimatedLogoHalo> {
  @override
  void initState() {
    super.initState();
    startSecondsTicker();
  }

  @override
  void dispose() {
    stopSecondsTicker();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _HaloPainter(seconds, widget.isDark)),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  final ValueNotifier<double> seconds;
  final bool isDark;

  _HaloPainter(this.seconds, this.isDark) : super(repaint: seconds);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final t = seconds.value;
    final spin = 2 * math.pi * ((t / 5.2) % 1);
    // pulse oscillates 0.90 .. 1.07 over 4.6 s (ease in/out via cosine)
    final pulse = 0.985 + 0.085 * math.sin(2 * math.pi * t / 4.6);

    canvas.drawCircle(
      c,
      r * pulse,
      Paint()
        ..shader = RadialGradient(colors: [_authRed.withValues(alpha: isDark ? 0.42 : 0.24), Colors.transparent])
            .createShader(Rect.fromCircle(center: c, radius: r * pulse)),
    );

    final ringRect = Rect.fromCircle(center: c, radius: r * 0.93);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(spin);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawCircle(
      c,
      r * 0.93,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [Colors.transparent, _authRed, _authAmber, Colors.transparent],
          stops: const [0.0, 0.45, 0.75, 1.0],
        ).createShader(ringRect),
    );
    canvas.restore();

    canvas.drawCircle(
      c,
      r * 0.80,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _authRed.withValues(alpha: isDark ? 0.40 : 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _HaloPainter old) => old.isDark != isDark;
}
