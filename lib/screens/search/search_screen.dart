import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/song.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/song_tile.dart';
import '../playlists/playlist_detail_screen.dart';
import '../player/player_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final libraryState = ref.watch(libraryProvider).valueOrNull;
    final allSongs =
        libraryState is LibraryLoaded ? libraryState.songs : const <Song>[];
    final playlists = ref.watch(playlistsProvider);
    final query = _query.trim().toLowerCase();

    final songResults = query.isEmpty
        ? <Song>[]
        : allSongs.where((song) {
            return song.displayTitle.toLowerCase().contains(query) ||
                song.displayArtist.toLowerCase().contains(query) ||
                song.displayAlbum.toLowerCase().contains(query) ||
                (song.folderName?.toLowerCase().contains(query) ?? false);
          }).toList();
    final playlistResults = query.isEmpty
        ? []
        : playlists
            .where((playlist) => playlist.name.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: AppTextStyles.bodyLarge,
          decoration: const InputDecoration(
            hintText: 'Rechercher...',
            border: InputBorder.none,
            filled: false,
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              onPressed: () {
                _controller.clear();
                setState(() => _query = '');
              },
              icon: const Icon(Icons.close),
              tooltip: 'Effacer la recherche',
            ),
        ],
      ),
      body: query.isEmpty
          ? Center(
              child: Text(
                'Tapez pour rechercher',
                style: context.appBodyMedium,
              ),
            )
          : songResults.isEmpty && playlistResults.isEmpty
              ? Center(
                  child: Text(
                    'Aucun résultat',
                    style: context.appBodyMedium,
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: [
                    if (songResults.isNotEmpty) ...[
                      const Text('Chansons', style: AppTextStyles.titleLarge),
                      const SizedBox(height: 8),
                      ...List.generate(songResults.length, (index) {
                        final song = songResults[index];
                        return SongTile(
                          song: song,
                          onTap: () => PlayerScreen.openForQueue(
                            context,
                            ref,
                            songResults,
                            index,
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                    ],
                    if (playlistResults.isNotEmpty) ...[
                      const Text('Playlists', style: AppTextStyles.titleLarge),
                      const SizedBox(height: 8),
                      ...playlistResults.map(
                        (playlist) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.accentGreen.withValues(
                                alpha: 0.25,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.queue_music,
                              color: AppColors.accentGreen,
                            ),
                          ),
                          title: Text(
                            playlist.name,
                            style: AppTextStyles.titleMedium,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PlaylistDetailScreen(
                                playlistId: playlist.id,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
