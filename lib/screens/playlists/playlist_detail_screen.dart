import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/song.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/song_tile.dart';
import '../player/player_screen.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  final String playlistId;

  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    final matchingPlaylists = playlists.where((item) => item.id == playlistId);
    if (matchingPlaylists.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Playlist introuvable')),
      );
    }
    final playlist = matchingPlaylists.first;

    final libraryState = ref.watch(libraryProvider).valueOrNull;
    final allSongs =
        libraryState is LibraryLoaded ? libraryState.songs : const <Song>[];
    final songs = playlist.songIds
        .map((id) => allSongs.where((song) => song.id == id).firstOrNull)
        .whereType<Song>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          IconButton(
            onPressed: () async {
              final newName = await _promptText(
                context,
                title: 'Renommer la playlist',
                initial: playlist.name,
              );
              if (newName != null && newName.trim().isNotEmpty) {
                await ref
                    .read(playlistsProvider.notifier)
                    .rename(playlistId, newName);
              }
            },
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Renommer',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DurationFormatter.songsCount(songs.length),
              style: context.appBodySmall,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: songs.isEmpty
                  ? Center(
                      child: Text(
                        'Playlist vide.\nAjoutez des chansons depuis la Bibliothèque.',
                        textAlign: TextAlign.center,
                        style: context.appBodyMedium,
                      ),
                    )
                  : ListView.builder(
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
                          onMoreTap: () async {
                            await ref
                                .read(playlistsProvider.notifier)
                                .removeSong(playlistId, song.id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Retiré de la playlist'),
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

Future<String?> _promptText(
  BuildContext context, {
  required String title,
  String? hint,
  String? initial,
}) async {
  var enteredText = initial ?? '';
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        style: AppTextStyles.bodyLarge,
        decoration: InputDecoration(hintText: hint),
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
