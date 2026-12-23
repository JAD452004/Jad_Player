import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/song.dart';
import '../../providers/history_provider.dart';
import '../../providers/library_provider.dart';
import '../../widgets/song_tile.dart';
import '../player/player_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    final libraryState = ref.watch(libraryProvider).valueOrNull;
    final allSongs =
        libraryState is LibraryLoaded ? libraryState.songs : const <Song>[];
    final songs = history
        .map((entry) =>
            allSongs.where((song) => song.id == entry.songId).firstOrNull)
        .whereType<Song>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Récemment écoutées'),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Effacer l’historique ?'),
                    content: const Text('Cette action est irréversible.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Annuler'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text(
                          'Effacer',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(historyProvider.notifier).clear();
                }
              },
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Effacer l’historique',
            ),
        ],
      ),
      body: songs.isEmpty
          ? Center(
              child: Text(
                'Aucune chanson écoutée pour le moment.',
                style: context.appBodyMedium,
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                return SongTile(
                  song: song,
                  onTap: () => PlayerScreen.openForQueue(
                    context,
                    ref,
                    songs,
                    index,
                  ),
                );
              },
            ),
    );
  }
}
