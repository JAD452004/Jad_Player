import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/player_state.dart' as player_state;
import '../../models/song.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/album_art.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  static void open(BuildContext context) {
    Navigator.of(context).push<void>(_playerRoute());
  }

  static void openForQueue(
    BuildContext context,
    WidgetRef ref,
    List<Song> songs,
    int index,
  ) {
    final playback = ref.read(playerProvider.notifier).playQueue(songs, index);
    Navigator.of(context).push<void>(_playerRoute());
    playback.catchError((Object error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de démarrer la lecture.')),
      );
    });
  }

  static PageRouteBuilder<void> _playerRoute() {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => const PlayerScreen(),
      transitionsBuilder: (_, animation, __, child) {
        final offset = Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        return SlideTransition(position: offset, child: child);
      },
    );
  }

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with SingleTickerProviderStateMixin {
  double? _dragValue;
  late final AnimationController _rotationController;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _isPlaying) {
          _rotationController.repeat();
        }
      });
  }

  void _syncRotation(bool isPlaying) {
    _isPlaying = isPlaying;
    if (isPlaying && !_rotationController.isAnimating) {
      _rotationController.forward(from: _rotationController.value);
    } else if (!isPlaying && _rotationController.isAnimating) {
      _rotationController.stop(canceled: false);
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      playerProvider.select((state) => state.isPlaying),
      (previous, isPlaying) => _syncRotation(isPlaying),
    );

    final state = ref.watch(playerProvider);
    _syncRotation(state.isPlaying);
    final song = state.currentSong;
    final isFavorite = ref.watch(
      favoritesProvider.select(
        (ids) => song != null && ids.contains(song.id),
      ),
    );
    final notifier = ref.read(playerProvider.notifier);
    final progress = state.duration.inMilliseconds > 0
        ? (state.position.inMilliseconds / state.duration.inMilliseconds)
            .clamp(0.0, 1.0)
            .toDouble()
        : 0.0;

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: song == null
            ? Center(
                child: Text(
                  'Aucune lecture en cours',
                  style: context.appBodyMedium,
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.screenPadding,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: context.appTextPrimary,
                            size: 30,
                          ),
                          tooltip: 'Fermer',
                        ),
                        const Expanded(
                          child: Text(
                            'Lecture en cours',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.titleMedium,
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              _showOptionsSheet(context, ref, song),
                          icon: Icon(
                            Icons.more_vert,
                            color: context.appTextPrimary,
                          ),
                          tooltip: 'Options',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 260),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  blurRadius: 28,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: GestureDetector(
                              onTap: notifier.togglePlayPause,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  _VinylDisc(
                                    spinAnimation: _rotationController,
                                    centerArtwork: _VinylCenter(song: song),
                                  ),
                                  IgnorePointer(
                                    child: Container(
                                      width: 242,
                                      height: 242,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: SweepGradient(
                                          colors: [
                                            Colors.white.withValues(alpha: 0.0),
                                            Colors.white
                                                .withValues(alpha: 0.08),
                                            Colors.white.withValues(alpha: 0.0),
                                            Colors.white
                                                .withValues(alpha: 0.06),
                                            Colors.white.withValues(alpha: 0.0),
                                          ],
                                          stops: const [
                                            0,
                                            0.14,
                                            0.32,
                                            0.68,
                                            1,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        end: state.isPlaying
                                            ? 0.28 + progress * 0.27
                                            : -0.08,
                                      ),
                                      duration:
                                          const Duration(milliseconds: 500),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, angle, child) =>
                                          Transform.rotate(
                                        angle: angle,
                                        alignment: const Alignment(0, -0.8),
                                        child: child,
                                      ),
                                      child: const _TonearmWidget(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const SizedBox(width: 40),
                        Expanded(
                          child: Text(
                            song.displayTitle,
                            style: AppTextStyles.titleLarge,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          onPressed: () => ref
                              .read(favoritesProvider.notifier)
                              .toggle(song.id),
                          tooltip: isFavorite
                              ? 'Retirer des favoris'
                              : 'Ajouter aux favoris',
                          constraints: const BoxConstraints.tightFor(
                            width: 40,
                            height: 40,
                          ),
                          padding: EdgeInsets.zero,
                          splashRadius: 20,
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                              scale: animation,
                              child: child,
                            ),
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              key: ValueKey(isFavorite),
                              color: isFavorite
                                  ? AppColors.accentRed
                                  : context.appTextSecondary,
                              size: 23,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      song.displayArtist,
                      style: context.appBodySmall,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (song.folderName != null) ...[
                      const SizedBox(height: 5),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.folder_outlined,
                            size: 14,
                            color: context.appTextTertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            song.folderName!,
                            style: context.appBodySmall.copyWith(
                              color: context.appTextTertiary,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    _ProgressBar(
                      position: state.position,
                      duration: state.duration,
                      dragValue: _dragValue,
                      onDragStart: (value) =>
                          setState(() => _dragValue = value),
                      onDragChanged: (value) =>
                          setState(() => _dragValue = value),
                      onDragEnd: (value) async {
                        setState(() => _dragValue = null);
                        await notifier.seek(
                          Duration(
                            milliseconds:
                                (value * state.duration.inMilliseconds).round(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _IconButton(
                          icon: Icons.shuffle_rounded,
                          active: state.shuffleEnabled,
                          onTap: notifier.toggleShuffle,
                          tooltip: 'Aléatoire',
                        ),
                        _IconButton(
                          icon: Icons.skip_previous_rounded,
                          size: 40,
                          onTap: notifier.previous,
                          tooltip: 'Précédent',
                        ),
                        _BigPlayPauseButton(
                          isPlaying: state.isPlaying,
                          isLoading: state.isLoading,
                          onTap: notifier.togglePlayPause,
                        ),
                        _IconButton(
                          icon: Icons.skip_next_rounded,
                          size: 40,
                          onTap: notifier.next,
                          tooltip: 'Suivant',
                        ),
                        _IconButton(
                          icon: state.repeatMode == player_state.RepeatMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          active:
                              state.repeatMode != player_state.RepeatMode.off,
                          onTap: notifier.cycleRepeatMode,
                          tooltip: 'Répéter',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Icon(
                          Icons.volume_down_rounded,
                          color: context.appTextSecondary,
                          size: 22,
                        ),
                        Expanded(
                          child: Slider(
                            value: state.volume,
                            min: 0,
                            max: 1,
                            activeColor: AppColors.primary,
                            inactiveColor: context.appDivider,
                            onChanged: notifier.setVolume,
                          ),
                        ),
                        Icon(
                          Icons.volume_up_rounded,
                          color: context.appTextSecondary,
                          size: 22,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
      ),
    );
  }

  void _showOptionsSheet(BuildContext context, WidgetRef ref, Song song) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Consumer(
        builder: (sheetContext, sheetRef, _) {
          final isFavorite =
              sheetRef.watch(favoritesProvider).contains(song.id);
          final playlists = sheetRef.watch(playlistsProvider);

          return SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: sheetContext.appDivider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite
                          ? AppColors.accentRed
                          : sheetContext.appTextPrimary,
                    ),
                    title: Text(
                      isFavorite
                          ? 'Retirer des favoris'
                          : 'Ajouter aux favoris',
                      style: AppTextStyles.bodyLarge,
                    ),
                    onTap: () async {
                      await sheetRef
                          .read(favoritesProvider.notifier)
                          .toggle(song.id);
                      if (!sheetContext.mounted) return;
                      Navigator.pop(sheetContext);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isFavorite
                                ? 'Retiré des favoris'
                                : 'Ajouté aux favoris',
                          ),
                        ),
                      );
                    },
                  ),
                  Divider(color: sheetContext.appDivider, height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Ajouter à une playlist',
                        style: context.appLabelMedium,
                      ),
                    ),
                  ),
                  if (playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(
                        'Aucune playlist. Créez-en une.',
                        style: context.appBodySmall,
                      ),
                    ),
                  ...playlists.map(
                    (playlist) => ListTile(
                      leading: const Icon(
                        Icons.queue_music,
                        color: AppColors.accentGreen,
                      ),
                      title: Text(
                        playlist.name,
                        style: AppTextStyles.bodyLarge,
                      ),
                      onTap: () async {
                        await sheetRef
                            .read(playlistsProvider.notifier)
                            .addSong(playlist.id, song.id);
                        if (!sheetContext.mounted) return;
                        Navigator.pop(sheetContext);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Ajouté à ${playlist.name}'),
                          ),
                        );
                      },
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.add, color: AppColors.primary),
                    title: const Text(
                      'Nouvelle playlist...',
                      style: TextStyle(color: AppColors.primary),
                    ),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      final name = await _promptPlaylistName(context);
                      if (name == null ||
                          name.trim().isEmpty ||
                          !context.mounted) {
                        return;
                      }
                      final notifier = ref.read(playlistsProvider.notifier);
                      final created = await notifier.create(name);
                      await notifier.addSong(created.id, song.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Ajouté à ${created.name}')),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VinylDisc extends StatelessWidget {
  final Animation<double> spinAnimation;
  final Widget centerArtwork;

  const _VinylDisc({
    required this.spinAnimation,
    required this.centerArtwork,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 246,
      height: 246,
      child: AnimatedBuilder(
        animation: spinAnimation,
        builder: (context, _) {
          final angle = spinAnimation.value * math.pi * 2;
          return Stack(
            fit: StackFit.expand,
            children: [
              Transform.rotate(
                angle: angle,
                child: RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _VinylGroovesPainter(
                            surface: context.appSurfaceElevated,
                            background: context.appBackground,
                            foreground: context.appTextPrimary,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _VinylSheenPainter(
                            foreground: context.appTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Center(child: RepaintBoundary(child: centerArtwork)),
            ],
          );
        },
      ),
    );
  }
}

class _VinylCenter extends StatelessWidget {
  const _VinylCenter({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: context.appSurfaceElevated,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.75),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.12),
            blurRadius: 14,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: AlbumArt(
              artworkUri: song.albumArtUri,
              size: 88,
              radius: 44,
            ),
          ),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: context.appBackground, width: 3),
            ),
          ),
        ],
      ),
    );
  }
}

class _VinylGroovesPainter extends CustomPainter {
  const _VinylGroovesPainter({
    required this.surface,
    required this.background,
    required this.foreground,
  });

  final Color surface;
  final Color background;
  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final diskRect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [surface, background],
        ).createShader(diskRect),
    );

    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (double grooveRadius = 58;
        grooveRadius < radius - 4;
        grooveRadius += 4) {
      groovePaint.color = foreground.withValues(
        alpha: grooveRadius % 16 < 4 ? 0.11 : 0.035,
      );
      canvas.drawCircle(center, grooveRadius, groovePaint);
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.primary.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylGroovesPainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.background != background ||
      oldDelegate.foreground != foreground;
}

class _VinylSheenPainter extends CustomPainter {
  const _VinylSheenPainter({
    required this.foreground,
  });

  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final diskRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Colors.transparent,
            foreground.withValues(alpha: 0.11),
            Colors.transparent,
            foreground.withValues(alpha: 0.05),
            Colors.transparent,
          ],
          stops: const [0, 0.18, 0.36, 0.68, 1],
        ).createShader(diskRect),
    );

    canvas.drawArc(
      diskRect.deflate(7),
      -math.pi / 2,
      math.pi / 5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary.withValues(alpha: 0.72),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylSheenPainter oldDelegate) =>
      oldDelegate.foreground != foreground;
}

class _TonearmWidget extends StatelessWidget {
  const _TonearmWidget();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 174,
      child: Column(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: context.appSurfaceElevated,
              shape: BoxShape.circle,
              border:
                  Border.all(color: AppColors.primary.withValues(alpha: 0.8)),
            ),
            child: Center(
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [context.appTextPrimary, context.appTextSecondary],
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Container(
            width: 14,
            height: 25,
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: AppColors.primary, width: 1),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final Duration position;
  final Duration duration;
  final double? dragValue;
  final ValueChanged<double> onDragStart;
  final ValueChanged<double> onDragChanged;
  final ValueChanged<double> onDragEnd;

  const _ProgressBar({
    required this.position,
    required this.duration,
    required this.dragValue,
    required this.onDragStart,
    required this.onDragChanged,
    required this.onDragEnd,
  });

  @override
  Widget build(BuildContext context) {
    final total = duration.inMilliseconds;
    final current = total <= 0
        ? 0.0
        : (position.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
    final value = dragValue ?? current;
    final shownPosition = dragValue != null
        ? Duration(milliseconds: (dragValue! * total).round())
        : position;

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: value,
            activeColor: AppColors.primary,
            inactiveColor: context.appDivider,
            onChangeStart: onDragStart,
            onChanged: onDragChanged,
            onChangeEnd: onDragEnd,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DurationFormatter.format(shownPosition),
                style: context.appDuration,
              ),
              Text(
                DurationFormatter.format(duration),
                style: context.appDuration,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final String tooltip;
  final double size;

  const _IconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.active = false,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(
        icon,
        size: size,
        color: active ? AppColors.primary : context.appTextPrimary,
      ),
      splashRadius: 24,
    );
  }
}

class _BigPlayPauseButton extends StatelessWidget {
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onTap;

  const _BigPlayPauseButton({
    required this.isPlaying,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: isLoading
            ? const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Colors.black,
                ),
              )
            : Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.black,
                size: 36,
              ),
      ),
    );
  }
}

Future<String?> _promptPlaylistName(BuildContext context) async {
  var enteredText = '';
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Nouvelle playlist'),
      content: TextFormField(
        autofocus: true,
        style: AppTextStyles.bodyLarge,
        decoration: const InputDecoration(hintText: 'Nom'),
        onChanged: (value) => enteredText = value,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, enteredText),
          child: const Text('Valider'),
        ),
      ],
    ),
  );
}
