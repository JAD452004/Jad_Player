import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/song.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/library_provider.dart';
import '../../widgets/song_tile.dart';
import '../player/player_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteIds = ref.watch(favoritesProvider);
    final libraryState = ref.watch(libraryProvider).valueOrNull;
    final allSongs =
        libraryState is LibraryLoaded ? libraryState.songs : const <Song>[];
    final favorites =
        allSongs.where((song) => favoriteIds.contains(song.id)).toList();

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            const Text('Favoris', style: AppTextStyles.headlineMedium),
            const SizedBox(height: 4),
            Text(
              DurationFormatter.songsCount(favorites.length),
              style: context.appBodySmall,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: favorites.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_outline,
                            color: context.appTextSecondary,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Aucun favori pour le moment.\nAjoutez des chansons avec le cœur.',
                            textAlign: TextAlign.center,
                            style: context.appBodyMedium,
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: favorites.length,
                      itemBuilder: (context, index) {
                        final song = favorites[index];
                        return SongTile(
                          song: song,
                          onTap: () => PlayerScreen.openForQueue(
                            context,
                            ref,
                            favorites,
                            index,
                          ),
                          onMoreTap: () async {
                            await ref
                                .read(favoritesProvider.notifier)
                                .toggle(song.id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Retiré des favoris'),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
