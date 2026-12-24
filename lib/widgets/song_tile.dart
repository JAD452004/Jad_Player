import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/duration_formatter.dart';
import '../models/song.dart';
import '../providers/favorites_provider.dart';
import '../providers/player_provider.dart';
import 'album_art.dart';

class SongTile extends ConsumerWidget {
  final Song song;
  final VoidCallback? onTap;
  final VoidCallback? onMoreTap;

  const SongTile({
    super.key,
    required this.song,
    this.onTap,
    this.onMoreTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesProvider.select((ids) => ids.contains(song.id)),
    );
    final playback = ref.watch(
      playerProvider.select(
        (state) => (state.currentSong?.id, state.isPlaying),
      ),
    );
    final isCurrentSong = playback.$1 == song.id;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: context.appDivider.withValues(alpha: 0.65),
            ),
          ),
        ),
        child: Row(
          children: [
            AlbumArt(artworkUri: song.albumArtUri, size: 48, radius: 8),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          song.displayTitle,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: isCurrentSong ? AppColors.primary : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isCurrentSong) ...[
                        const SizedBox(width: 6),
                        Icon(
                          playback.$2
                              ? Icons.graphic_eq_rounded
                              : Icons.pause_circle_outline_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.folderName == null
                        ? song.displayArtist
                        : '${song.displayArtist}  ·  ${song.folderName}',
                    style: context.appBodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              DurationFormatter.format(song.duration),
              style: context.appDuration,
            ),
            IconButton(
              onPressed: () =>
                  ref.read(favoritesProvider.notifier).toggle(song.id),
              tooltip:
                  isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color:
                    isFavorite ? AppColors.accentRed : context.appTextSecondary,
                size: 20,
              ),
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
            if (onMoreTap != null) ...[
              const SizedBox(width: 4),
              IconButton(
                onPressed: onMoreTap,
                tooltip: 'Plus d’options',
                icon: Icon(
                  Icons.more_vert,
                  color: context.appTextSecondary,
                  size: 20,
                ),
                splashRadius: 20,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
