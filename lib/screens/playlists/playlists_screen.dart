import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/duration_formatter.dart';
import '../../providers/playlist_provider.dart';
import 'playlist_detail_screen.dart';

class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    final shouldShow =
        _scrollController.hasClients && _scrollController.offset > 180;
    if (shouldShow != _showScrollToTop && mounted) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final playlists = ref.watch(playlistsProvider);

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
            Row(
              children: [
                const Expanded(
                  child: Text('Playlists', style: AppTextStyles.headlineMedium),
                ),
                IconButton(
                  onPressed: () => _createPlaylist(context, ref),
                  icon: const Icon(Icons.add, color: AppColors.primary),
                  tooltip: 'Créer une playlist',
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              DurationFormatter.songsCount(playlists.length),
              style: context.appBodySmall,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: playlists.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.queue_music,
                            color: context.appTextSecondary,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Aucune playlist.\nAppuyez sur + pour en créer une.',
                            textAlign: TextAlign.center,
                            style: context.appBodyMedium,
                          ),
                        ],
                      ),
                          )
                        : ListView.separated(
                      controller: _scrollController,
                      itemCount: playlists.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final playlist = playlists[index];
                        return _PlaylistTile(
                          title: playlist.name,
                          count: playlist.songIds.length,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PlaylistDetailScreen(
                                  playlistId: playlist.id,
                                ),
                              ),
                            );
                          },
                          onDelete: () => _confirmDelete(
                            context,
                            ref,
                            playlist.id,
                            playlist.name,
                          ),
                        );
                      },
                    ),
                  ),
                  if (_showScrollToTop)
                    Positioned(
                      right: 8,
                      bottom: 12,
                      child: FloatingActionButton.small(
                        heroTag: 'playlists-scroll-to-top',
                        tooltip: 'Retour en haut',
                        onPressed: () => _scrollController.animateTo(
                          0,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        ),
                        child: const Icon(Icons.keyboard_arrow_up_rounded),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createPlaylist(BuildContext context, WidgetRef ref) async {
    final name = await _promptText(
      context,
      title: 'Nouvelle playlist',
      hint: 'Nom',
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(playlistsProvider.notifier).create(name);
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer la playlist ?'),
        content: Text('« $name » sera supprimée définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(playlistsProvider.notifier).delete(id);
    }
  }
}

Future<String?> _promptText(
  BuildContext context, {
  required String title,
  String? hint,
}) async {
  var enteredText = '';
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextFormField(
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

class _PlaylistTile extends StatelessWidget {
  final String title;
  final int count;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _PlaylistTile({
    required this.title,
    required this.count,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.accentGreen.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.queue_music,
                color: AppColors.accentGreen,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DurationFormatter.songsCount(count),
                    style: context.appBodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Supprimer la playlist',
              icon: Icon(
                Icons.delete_outline,
                color: context.appTextSecondary,
                size: 20,
              ),
              splashRadius: 20,
            ),
          ],
        ),
      ),
    );
  }
}
