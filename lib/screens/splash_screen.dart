import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';

/// Plays the doodle intro once, then fades to [child].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.child});
  final Widget child;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  Timer? timer;
  bool done = false;

  @override
  void initState() {
    super.initState();
    // Refresh the saved profile meanwhile. It does nothing when logged out.
    unawaited(context.read<AuthProvider>().refreshProfile());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.value = 1;
      } else {
        controller.forward();
      }
      timer = Timer(const Duration(milliseconds: 2800), () => setState(() => done = true));
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: done
            ? widget.child
            : Scaffold(
                body: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Flexible(
                            child: AspectRatio(
                              aspectRatio: 360 / 260,
                              child: CustomPaint(painter: _Doodle(controller)),
                            ),
                          ),
                          const SizedBox(height: 24),
                          FadeTransition(
                            opacity: CurvedAnimation(
                                parent: controller, curve: const Interval(.55, 1)),
                            child: const Column(children: [
                              Text('MALAZ 360',
                                  style: TextStyle(
                                      fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 3)),
                              SizedBox(height: 4),
                              Text('Property operations',
                                  style: TextStyle(fontSize: 15, color: AppColors.muted)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
      );
}

/// Hand-drawn neighbourhood on a 360 x 260 canvas, sketched stroke by stroke.
class _Doodle extends CustomPainter {
  _Doodle(this.t) : super(repaint: t);
  final Animation<double> t;

  static Path _line(List<double> p) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    return path;
  }

  static Path _rect(double x, double y, double w, double h) =>
      Path()..addRRect(RRect.fromLTRBR(x, y, x + w, y + h, const Radius.circular(3)));

  static final _strokes = <Path>[
    // ground
    Path()
      ..moveTo(10, 222)
      ..quadraticBezierTo(180, 214, 350, 222),
    // house with chimney, door and window
    _line([30, 219, 30, 158, 72, 122, 114, 158, 114, 219]),
    _line([20, 166, 72, 122, 124, 166]),
    _line([92, 138, 92, 120, 104, 120, 104, 149]),
    _rect(44, 182, 22, 37),
    _rect(78, 170, 24, 22),
    _line([90, 170, 90, 192]),
    // tower
    _line([134, 218, 134, 62, 176, 46, 218, 62, 218, 218]),
    _line([176, 46, 176, 24]),
    for (var row = 0; row < 5; row++)
      for (var col = 0; col < 3; col++) _rect(146.0 + col * 23, 76.0 + row * 24, 13, 13),
    _rect(164, 196, 24, 22),
    // arched villa with dome
    _line([232, 219, 232, 140, 306, 140, 306, 219]),
    Path()
      ..moveTo(244, 140)
      ..cubicTo(244, 102, 294, 102, 294, 140),
    _line([269, 112, 269, 98]),
    for (final x in const [242.0, 262.0, 282.0])
      Path()
        ..moveTo(x, 200)
        ..lineTo(x, 172)
        ..quadraticBezierTo(x + 7, 156, x + 14, 172)
        ..lineTo(x + 14, 200),
    // palm tree
    Path()
      ..moveTo(330, 220)
      ..quadraticBezierTo(322, 185, 328, 152),
    for (final e in const [(-26.0, 6.0), (-18.0, -16.0), (14.0, -18.0), (24.0, 6.0)])
      Path()
        ..moveTo(328, 152)
        ..quadraticBezierTo(328 + e.$1 / 2, 138 + e.$2 / 2, 328 + e.$1, 152 + e.$2),
    // location pin
    Path()
      ..moveTo(72, 100)
      ..cubicTo(44, 70, 54, 46, 72, 46)
      ..cubicTo(90, 46, 100, 70, 72, 100),
    Path()..addOval(Rect.fromCircle(center: const Offset(72, 66), radius: 7)),
    // key
    Path()..addOval(Rect.fromCircle(center: const Offset(254, 56), radius: 13)),
    _line([267, 56, 312, 56, 312, 68]),
    _line([298, 56, 298, 65]),
    // birds
    Path()
      ..moveTo(98, 34)
      ..quadraticBezierTo(105, 26, 112, 34)
      ..quadraticBezierTo(119, 26, 126, 34),
    // grass
    _line([122, 232, 138, 231]),
    _line([200, 234, 236, 233]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 260);
    final v = t.value;

    // Soft colour washes appear after the lines.
    final wash = ((v - .5) * 2).clamp(0.0, 1.0);
    final beige = Paint()..color = AppColors.border.withValues(alpha: .7 * wash);
    final gold = Paint()..color = AppColors.goldLight.withValues(alpha: .55 * wash);
    canvas.drawCircle(const Offset(184, 112), 98 * wash, beige..style = PaintingStyle.fill);
    canvas.drawPath(_line([30, 158, 72, 122, 114, 158])..close(), gold);
    canvas.drawRect(const Rect.fromLTRB(134, 62, 218, 218), Paint()
      ..color = AppColors.card.withValues(alpha: wash));
    canvas.drawPath(_strokes.firstWhere((p) => p.getBounds().left == 244), gold);

    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < _strokes.length; i++) {
      final start = i / _strokes.length * .7;
      final p = Curves.easeInOut.transform(((v - start) / .3).clamp(0.0, 1.0));
      if (p == 0) continue;
      pen.color = i >= _strokes.length - 8 && i < _strokes.length - 3
          ? AppColors.goldDark
          : AppColors.ink;
      for (final m in _strokes[i].computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * math.min(p, 1)), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_Doodle old) => false;
}