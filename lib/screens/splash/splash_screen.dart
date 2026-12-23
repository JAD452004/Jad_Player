import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.nextScreen = const MainShell()});

  final Widget nextScreen;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _navigationStarted = false;

  static const _duration = Duration(milliseconds: 3250);
  static const _logoAssetPath = 'assets/images/logo.png';

  double get _progress => _controller.value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _openMainScreen();
      });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
        _controller.value = 1;
        _openMainScreen();
      } else {
        _controller.forward();
      }
    });
  }

  Future<void> _openMainScreen() async {
    if (_navigationStarted || !mounted) return;
    _navigationStarted = true;
    await Future<void>.delayed(const Duration(milliseconds: 240));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (_, __, ___) => widget.nextScreen,
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildLogoImage(BuildContext context) {
    final foreground = Theme.of(context).colorScheme.onSurface;
    return ColorFiltered(
      // Rend le fond blanc du logo transparent pour garder l'emblème visible
      // sur le fond sombre de l'application.
      colorFilter: ColorFilter.matrix(<double>[
        0, 0, 0, 0, (foreground.r * 255).round().clamp(0, 255).toDouble(),
        0, 0, 0, 0, (foreground.g * 255).round().clamp(0, 255).toDouble(),
        0, 0, 0, 0, (foreground.b * 255).round().clamp(0, 255).toDouble(),
        -0.42, -0.42, -0.42, 0, 290,
      ]),
      child: Image.asset(_logoAssetPath, fit: BoxFit.contain),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = math.min(MediaQuery.sizeOf(context).width * 0.82, 420.0);
    final logoImage = _buildLogoImage(context);

    return Scaffold(
      backgroundColor: context.appBackground,
      body: Center(
        child: SizedBox(
          width: size,
          height: size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _progress;
              final iris = Curves.easeInOutCubic.transform(_segment(t, 0.16, 0.66));
              final rotation =
                  (1 - Curves.easeOutExpo.transform(_segment(t, 0.16, 0.76))) *
                      -0.91;
              final emblemScale =
                  0.80 +
                  0.20 * Curves.easeOutBack.transform(_segment(t, 0.16, 0.74));
              final logoSheen = _segment(t, 0.58, 0.94);

              final jadProgress =
                  Curves.easeOutCubic.transform(_segment(t, 0.52, 0.88));
              final playerProgress =
                  Curves.easeOutCubic.transform(_segment(t, 0.58, 0.90));
              final lineIn =
                  Curves.easeOutExpo.transform(_segment(t, 0.48, 0.78));
              final lineSettle =
                  Curves.easeInOutCubic.transform(_segment(t, 0.80, 1));
              final lineScale = lineIn * (1 - lineSettle * 0.70);
              final lineOpacity =
                  _segment(t, 0.48, 0.60) * (1 - lineSettle * 0.38);

              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _VinylTurntablePainter(
                      progress: t,
                      color: context.appTextPrimary,
                      accent: AppColors.primary,
                    ),
                  ),
                  Opacity(
                    opacity: _segment(t, 0.14, 0.30),
                    child: Transform.rotate(
                      angle: rotation,
                      alignment: const Alignment(-0.04, -0.16),
                      child: Transform.scale(
                        scale: emblemScale,
                        alignment: const Alignment(-0.04, -0.16),
                        child: ClipPath(
                          clipper: iris >= 0.995 ? null : _IrisClipper(iris),
                          child: ClipRect(
                            clipper: const _LogoClipper(
                              left: 0,
                              right: 1,
                              top: 0,
                              bottom: 0.61,
                            ),
                            child: logoImage,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (logoSheen > 0 && logoSheen < 1)
                    Positioned(
                      left: size * 0.18,
                      right: size * 0.18,
                      top: size * 0.22,
                      bottom: size * 0.38,
                      child: ClipRect(
                        child: Opacity(
                          opacity: math.sin(logoSheen * math.pi) * 0.30,
                          child: Transform.translate(
                            offset: Offset((logoSheen * 2 - 1) * size * 0.62, 0),
                            child: Transform(
                              transform: Matrix4.skewX(-0.38),
                              child: FractionallySizedBox(
                                widthFactor: 0.34,
                                heightFactor: 1,
                                alignment: Alignment.centerLeft,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        Colors.white.withValues(alpha: 0.85),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: size * 0.10,
                    right: size * 0.10,
                    top: size * 0.665,
                    height: size * 0.12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: _segment(t, 0.52, 0.72),
                          child: Transform.translate(
                            offset: Offset(0, (1 - jadProgress) * 16),
                            child: Text(
                              'JAD',
                              style: TextStyle(
                                color: context.appTextPrimary,
                                fontSize: size * 0.10,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: size * 0.018),
                        Opacity(
                          opacity: _segment(t, 0.58, 0.78),
                          child: Transform.translate(
                            offset: Offset(0, (1 - playerProgress) * 16),
                            child: Text(
                              'PLAYER',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: size * 0.10,
                                fontWeight: FontWeight.w400,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: size * 0.24,
                    right: size * 0.24,
                    top: size * 0.785,
                    child: Opacity(
                      opacity: lineOpacity,
                      child: Transform.scale(
                        scaleX: lineScale.clamp(0.0, 1.0).toDouble(),
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

double _segment(double value, double start, double end) =>
    ((value - start) / (end - start)).clamp(0.0, 1.0).toDouble();

class _LogoClipper extends CustomClipper<Rect> {
  const _LogoClipper({
    required this.left,
    required this.right,
    required this.top,
    required this.bottom,
  });

  final double left;
  final double right;
  final double top;
  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
        size.width * left,
        size.height * top,
        size.width * right,
        size.height * bottom,
      );

  @override
  bool shouldReclip(covariant _LogoClipper oldClipper) =>
      oldClipper.left != left ||
      oldClipper.right != right ||
      oldClipper.top != top ||
      oldClipper.bottom != bottom;
}

class _IrisClipper extends CustomClipper<Path> {
  const _IrisClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.42);
    return Path()
      ..addOval(
        Rect.fromCircle(center: center, radius: size.width * 0.42 * progress),
      );
  }

  @override
  bool shouldReclip(covariant _IrisClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _VinylTurntablePainter extends CustomPainter {
  const _VinylTurntablePainter({
    required this.progress,
    required this.color,
    required this.accent,
  });

  final double progress;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.42);
    final fadeIn = Curves.easeOutCubic.transform(_segment(progress, 0, 0.32));
    final fadeOut = 1 - _segment(progress, 0.70, 1) * 0.72;
    final alpha = fadeIn * fadeOut;
    if (alpha <= 0.001) return;

    final discRadius = size.width * 0.41 * (0.86 + fadeIn * 0.14);
    final discBounds = Rect.fromCircle(center: center, radius: discRadius);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * 1.66);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawCircle(
      center,
      discRadius,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Colors.transparent,
            color.withValues(alpha: 0.09 * alpha),
            Colors.transparent,
            Colors.transparent,
            color.withValues(alpha: 0.0675 * alpha),
            Colors.transparent,
          ],
          stops: const [0, 0.12, 0.25, 0.50, 0.62, 0.78],
        ).createShader(discBounds),
    );
    canvas.restore();

    const grooveRadii = [0.21, 0.26, 0.31, 0.36, 0.41];
    for (var index = 0; index < grooveRadii.length; index++) {
      canvas.drawCircle(
        center,
        size.width * grooveRadii[index],
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = index == 2 ? 1.15 : 0.8
          ..color = (index == 1 ? accent : color)
              .withValues(alpha: alpha * (index == 1 ? 0.36 : 0.14)),
      );
    }

    final armDrop = Curves.easeOutCubic.transform(_segment(progress, 0.06, 0.38));
    final armAngle = (-44 + armDrop * 26) * math.pi / 180;
    final pivot = Offset(size.width * 0.83, size.height * 0.14);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(armAngle);
    canvas.drawCircle(
      Offset.zero,
      5,
      Paint()..color = color.withValues(alpha: alpha * 0.65),
    );
    canvas.drawLine(
      Offset.zero,
      Offset(0, size.height * 0.30),
      Paint()
        ..color = color.withValues(alpha: alpha * 0.60)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(0, size.height * 0.30),
      4,
      Paint()..color = accent.withValues(alpha: alpha),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VinylTurntablePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.accent != accent;
}
