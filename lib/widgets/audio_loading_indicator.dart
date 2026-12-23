import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

class AudioLoadingIndicator extends StatefulWidget {
  const AudioLoadingIndicator({super.key});

  @override
  State<AudioLoadingIndicator> createState() => _AudioLoadingIndicatorState();
}

class _AudioLoadingIndicatorState extends State<AudioLoadingIndicator>
    with SingleTickerProviderStateMixin {
  static const _cycle = Duration(milliseconds: 1500);
  static const _slowCycle = Duration(milliseconds: 3600);
  static const _phaseOffsets = <double>[
    0.49,
    0.35,
    0.21,
    0.07,
    0.07,
    0.21,
    0.35,
    0.49,
  ];

  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycle)..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    _controller
      ..stop()
      ..repeat(period: reduceMotion ? _slowCycle : _cycle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Chargement des fichiers audio',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => SizedBox(
              height: 31,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(_phaseOffsets.length, (index) {
                  final phase = _phase(index);
                  final motion = _motionAt(phase);
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == _phaseOffsets.length - 1 ? 0 : 11,
                    ),
                    child: Opacity(
                      opacity: motion.$1,
                      child: Transform.scale(
                        scaleY: motion.$2,
                        child: Container(
                          width: 6,
                          height: 13,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Chargement des fichiers audio',
            style: AppTextStyles.bodyMedium.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  double _phase(int index) {
    final phase = _controller.value + _phaseOffsets[index];
    return (phase % 1 + 1) % 1;
  }

  (double, double) _motionAt(double phase) {
    if (phase < 0.3) {
      final progress = Curves.easeInOutCubic.transform(phase / 0.3);
      return (
        _lerp(0.28, 1, progress),
        _lerp(0.55, 1.85, progress),
      );
    }
    if (phase < 0.6) {
      final progress = Curves.easeInOutCubic.transform((phase - 0.3) / 0.3);
      return (
        _lerp(1, 0.6, progress),
        _lerp(1.85, 0.9, progress),
      );
    }
    final progress = Curves.easeInOutCubic.transform((phase - 0.6) / 0.4);
    return (
      _lerp(0.6, 0.28, progress),
      _lerp(0.9, 0.55, progress),
    );
  }

  double _lerp(double start, double end, double progress) =>
      start + (end - start) * progress;
}
