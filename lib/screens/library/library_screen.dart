import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/song.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/album_art.dart';
import '../../widgets/audio_loading_indicator.dart';
import '../../widgets/smooth_content_switcher.dart';
import '../../widgets/song_tile.dart';
import '../player/player_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _showSearch = false;
  late final TabController _tabController;
  final List<ScrollController> _tabScrollControllers =
      List.generate(4, (_) => ScrollController());
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_updateScrollButton);
    for (final controller in _tabScrollControllers) {
      controller.addListener(_updateScrollButton);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabController.removeListener(_updateScrollButton);
    _tabController.dispose();
    for (final controller in _tabScrollControllers) {
      controller
        ..removeListener(_updateScrollButton)
        ..dispose();
    }
    super.dispose();
  }

  void _updateScrollButton() {
    final controller = _tabScrollControllers[_tabController.index];
    final shouldShow = controller.hasClients && controller.offset > 180;
    if (shouldShow != _showScrollToTop && mounted) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  void _scrollToTop() {
    final controller = _tabScrollControllers[_tabController.index];
    if (!controller.hasClients) return;
    controller.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryProvider);
    final currentSort = ref.watch(librarySortProvider);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Bibliothèque',
                    style: AppTextStyles.headlineMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => _toggleSearch(ref),
                  icon: Icon(
                    _showSearch ? Icons.close : Icons.search,
                    color: context.appTextPrimary,
                  ),
                  tooltip: _showSearch ? 'Fermer la recherche' : 'Rechercher',
                ),
                PopupMenuButton<LibrarySort>(
                  icon: Icon(Icons.sort_rounded, color: context.appTextPrimary),
                  color: context.appSurface,
                  onSelected: (sort) {
                    ref.read(librarySortProvider.notifier).state = sort;
                  },
                  itemBuilder: (context) {
                    PopupMenuItem<LibrarySort> item(
                      LibrarySort value,
                      String label,
                    ) {
                      return PopupMenuItem<LibrarySort>(
                        value: value,
                        child: Row(
                          children: [
                            Icon(
                              currentSort == value
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 18,
                              color: currentSort == value
                                  ? AppColors.primary
                                  : context.appTextSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(label, style: AppTextStyles.bodyLarge),
                          ],
                        ),
                      );
                    }

                    return [
                      item(LibrarySort.title, 'Titre'),
                      item(LibrarySort.artist, 'Artiste'),
                      item(LibrarySort.album, 'Album'),
                      item(LibrarySort.dateAddedNewest, 'Plus récentes'),
                      item(LibrarySort.dateAddedOldest, 'Plus anciennes'),
                    ];
                  },
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: _showSearch
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        autofocus: true,
                        controller: _searchCtrl,
                        style: AppTextStyles.bodyLarge,
                        decoration: InputDecoration(
                          hintText: 'Rechercher titres, artistes, dossiers...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.primary,
                          ),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _query = '');
                                    ref
                                        .read(librarySearchQueryProvider.notifier)
                                        .state = '';
                                  },
                                  icon: const Icon(Icons.close),
                                  tooltip: 'Effacer la recherche',
                                ),
                        ),
                        onChanged: (value) {
                          setState(() => _query = value);
                          ref.read(librarySearchQueryProvider.notifier).state =
                              value;
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SmoothContentSwitcher(
                      child: state.when(
                        loading: () => const KeyedSubtree(
                          key: ValueKey('library-audio-loading'),
                          child: Center(child: AudioLoadingIndicator()),
                        ),
                        error: (error, _) => KeyedSubtree(
                          key: const ValueKey('library-error'),
                          child: _ErrorView(
                            message: error.toString(),
                            onRetry: () => ref.invalidate(libraryProvider),
                          ),
                        ),
                        data: (data) => KeyedSubtree(
                          key: const ValueKey('library-content'),
                          child: _buildBody(context, ref, data),
                        ),
                      ),
                    ),
                  ),
                  if (_showScrollToTop)
                    Positioned(
                      right: 8,
                      bottom: 12,
                      child: FloatingActionButton.small(
                        heroTag: 'library-scroll-to-top',
                        tooltip: 'Retour en haut',
                        onPressed: _scrollToTop,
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

  void _toggleSearch(WidgetRef ref) {
    final willShow = !_showSearch;
    if (!willShow) {
      _searchCtrl.clear();
      ref.read(librarySearchQueryProvider.notifier).state = '';
    }
    setState(() {
      _showSearch = willShow;
      _query = willShow ? _query : '';
    });
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, LibraryState data) {
    if (data is LibraryPermissionDenied) {
      return _PermissionDeniedView(
        onRetry: () => ref.invalidate(libraryProvider),
      );
    }
    if (data is LibraryError) {
      return _ErrorView(
        message: data.message,
        onRetry: () => ref.invalidate(libraryProvider),
      );
    }
    if (data is LibraryLoaded) {
      final songs = ref.watch(filteredSongsProvider);
      final query = ref.watch(librarySearchQueryProvider).trim();
      final currentSort = ref.watch(librarySortProvider);

      if (data.songs.isEmpty) {
        return Center(
          child: Text(
            'Aucune chanson trouvée sur cet appareil.',
            style: context.appBodyMedium,
            textAlign: TextAlign.center,
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              query.isEmpty
                  ? DurationFormatter.songsCount(songs.length)
                  : '${songs.length} résultat${songs.length > 1 ? 's' : ''}',
              style: context.appBodySmall,
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: context.appTextSecondary,
            indicatorColor: AppColors.primary,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: context.appDivider,
            labelStyle: AppTextStyles.labelLarge,
            unselectedLabelStyle: context.appBodyMedium,
            tabs: const [
              Tab(text: 'Titres'),
              Tab(text: 'Albums'),
              Tab(text: 'Artistes'),
              Tab(text: 'Dossiers'),
            ],
          ),
          Expanded(
            child: songs.isEmpty
                ? Center(
                    child: Text(
                      'Aucun résultat',
                      style: context.appBodyMedium,
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSongList(
                        context,
                        ref,
                        songs,
                        _tabScrollControllers[0],
                      ),
                      _buildCollectionList(
                        context,
                        songs,
                        (song) => song.displayAlbum,
                        'album',
                        _tabScrollControllers[1],
                        currentSort,
                      ),
                      _buildCollectionList(
                        context,
                        songs,
                        (song) => song.displayArtist,
                        'artiste',
                        _tabScrollControllers[2],
                        currentSort,
                      ),
                      _buildCollectionList(
                        context,
                        songs,
                        (song) => song.folderName ?? 'Dossier inconnu',
                        'dossier',
                        _tabScrollControllers[3],
                        currentSort,
                      ),
                    ],
                  ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildSongList(
    BuildContext context,
    WidgetRef ref,
    List<Song> songs,
    ScrollController controller,
  ) {
    return ListView.builder(
      controller: controller,
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return SongTile(
          song: song,
          onTap: () => PlayerScreen.openForQueue(context, ref, songs, index),
          onMoreTap: () => _showAddToPlaylistSheet(context, ref, song),
        );
      },
    );
  }

  Widget _buildCollectionList(
    BuildContext context,
    List<Song> songs,
    String Function(Song) nameForSong,
    String collectionType,
    ScrollController controller,
    LibrarySort currentSort,
  ) {
    final groups = <String, List<Song>>{};
    for (final song in songs) {
      final name = nameForSong(song).trim();
      if (name.isEmpty) continue;
      groups.putIfAbsent(name, () => <Song>[]).add(song);
    }

    if (groups.isEmpty) {
      return Center(
        child: Text('Aucun élément à afficher', style: context.appBodyMedium),
      );
    }

    final names = groups.keys.toList();
    if (currentSort == LibrarySort.dateAddedOldest ||
        currentSort == LibrarySort.dateAddedNewest) {
      final datesByName = <String, int>{};
      for (final entry in groups.entries) {
        final dates = entry.value.map((song) => song.dateAdded ?? 0);
        datesByName[entry.key] = dates.reduce(
          (first, second) => currentSort == LibrarySort.dateAddedNewest
              ? (first > second ? first : second)
              : (first < second ? first : second),
        );
      }
      names.sort((a, b) {
        final aDate = datesByName[a]!;
        final bDate = datesByName[b]!;
        final dateComparison = currentSort == LibrarySort.dateAddedOldest
            ? aDate.compareTo(bDate)
            : bDate.compareTo(aDate);
        if (dateComparison != 0) return dateComparison;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    } else {
      names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    }
    return ListView.separated(
      controller: controller,
      itemCount: names.length,
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      separatorBuilder: (_, __) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final name = names[index];
        final collectionSongs = groups[name]!;
        return _CollectionTile(
          title: name,
          subtitle: DurationFormatter.songsCount(collectionSongs.length),
          coverArtworkUri: collectionSongs.first.albumArtUri,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _CollectionSongsScreen(
                title: name,
                songs: collectionSongs,
                collectionType: collectionType,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddToPlaylistSheet(
    BuildContext parentContext,
    WidgetRef parentRef,
    Song song,
  ) {
    return showModalBottomSheet<void>(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: parentContext.appSurface,
      builder: (sheetContext) => SafeArea(
        child: Consumer(
          builder: (context, sheetRef, _) {
            final playlists = sheetRef.watch(playlistsProvider);
            final maxListHeight = MediaQuery.sizeOf(context).height * 0.55;

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Ajouter à une playlist',
                          style: AppTextStyles.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: Icon(
                          Icons.close,
                          color: context.appTextSecondary,
                        ),
                        tooltip: 'Fermer',
                      ),
                    ],
                  ),
                  if (playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Aucune playlist pour le moment.',
                        style: context.appBodyMedium,
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxListHeight),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: playlists.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final playlist = playlists[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.queue_music,
                              color: AppColors.accentGreen,
                            ),
                            title: Text(
                              playlist.name,
                              style: AppTextStyles.bodyLarge,
                            ),
                            subtitle: Text(
                              DurationFormatter.songsCount(
                                playlist.songIds.length,
                              ),
                              style: context.appBodySmall,
                            ),
                            onTap: () async {
                              await sheetRef
                                  .read(playlistsProvider.notifier)
                                  .addSong(playlist.id, song.id);
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                              if (!parentContext.mounted) return;
                              ScaffoldMessenger.of(parentContext).showSnackBar(
                                SnackBar(
                                  content: Text('Ajouté à ${playlist.name}'),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.add, color: AppColors.primary),
                    title: const Text(
                      'Nouvelle playlist...',
                      style: AppTextStyles.bodyLarge,
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _createPlaylistAndAddSong(parentContext, parentRef, song);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_forever_outlined,
                      color: AppColors.error,
                    ),
                    title: const Text(
                      'Supprimer définitivement',
                      style: TextStyle(color: AppColors.error),
                    ),
                    subtitle: Text(
                      'Retirer le fichier de cet appareil',
                      style: context.appBodySmall,
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _confirmDeleteSong(parentContext, parentRef, song);
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmDeleteSong(
    BuildContext context,
    WidgetRef ref,
    Song song,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer définitivement ?'),
        content: Text(
          '« ${song.displayTitle} » sera supprimée de la bibliothèque et de cet appareil.',
        ),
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
    if (confirmed != true || !context.mounted) return;

    try {
      final deleted =
          await ref.read(libraryServiceProvider).deleteSong(song.id);
      if (!context.mounted) return;
      if (!deleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suppression annulée ou impossible.')),
        );
        return;
      }

      await ref
          .read(playerProvider.notifier)
          .clearPlaybackForDeletedSong(song.id);
      if (ref.read(favoritesProvider).contains(song.id)) {
        await ref.read(favoritesProvider.notifier).toggle(song.id);
      }
      final playlists = ref.read(playlistsProvider).toList();
      for (final playlist in playlists) {
        if (playlist.songIds.contains(song.id)) {
          await ref
              .read(playlistsProvider.notifier)
              .removeSong(playlist.id, song.id);
        }
      }
      await ref.read(historyProvider.notifier).removeSong(song.id);
      ref.invalidate(libraryProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chanson supprimée de l’appareil.')),
        );
      }
    } on PlatformException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de supprimer ce fichier audio.'),
        ),
      );
    }
  }

  Future<void> _createPlaylistAndAddSong(
    BuildContext context,
    WidgetRef ref,
    Song song,
  ) async {
    final name = await _promptPlaylistName(context);
    if (name == null || name.trim().isEmpty || !mounted) return;

    final notifier = ref.read(playlistsProvider.notifier);
    final playlist = await notifier.create(name);
    await notifier.addSong(playlist.id, song.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Ajouté à ${playlist.name}')),
    );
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
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({
    required this.title,
    required this.subtitle,
    required this.coverArtworkUri,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String? coverArtworkUri;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: AlbumArt(artworkUri: coverArtworkUri, size: 56, radius: 10),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.titleMedium,
      ),
      subtitle: Text(subtitle, style: context.appBodySmall),
      trailing: Icon(Icons.chevron_right, color: context.appTextSecondary),
    );
  }
}

class _CollectionSongsScreen extends ConsumerStatefulWidget {
  const _CollectionSongsScreen({
    required this.title,
    required this.songs,
    required this.collectionType,
  });

  final String title;
  final List<Song> songs;
  final String collectionType;

  @override
  ConsumerState<_CollectionSongsScreen> createState() =>
      _CollectionSongsScreenState();
}

class _CollectionSongsScreenState
    extends ConsumerState<_CollectionSongsScreen> {
  LibrarySort _sort = LibrarySort.dateAddedOldest;

  @override
  Widget build(BuildContext context) {
    final songs = sortSongs(widget.songs, _sort);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          PopupMenuButton<LibrarySort>(
            tooltip: 'Trier les chansons',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (sort) => setState(() => _sort = sort),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: LibrarySort.dateAddedOldest,
                child: Row(
                  children: [
                    Icon(
                      _sort == LibrarySort.dateAddedOldest
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text('Ancien → récent'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: LibrarySort.dateAddedNewest,
                child: Row(
                  children: [
                    Icon(
                      _sort == LibrarySort.dateAddedNewest
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text('Récent → ancien'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '${widget.collectionType} · ${DurationFormatter.songsCount(songs.length)}',
              style: context.appBodySmall,
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: songs.length,
              itemBuilder: (context, index) => SongTile(
                song: songs[index],
                onTap: () =>
                    PlayerScreen.openForQueue(context, ref, songs, index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionDeniedView extends StatelessWidget {
  final VoidCallback onRetry;

  const _PermissionDeniedView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, color: AppColors.primary, size: 48),
          const SizedBox(height: 12),
          const Text(
            'Permission requise pour lire la musique',
            style: AppTextStyles.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Autorisez l’accès aux fichiers audio pour afficher votre bibliothèque.',
            style: context.appBodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _ErrorView({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 48),
          const SizedBox(height: 12),
          Text(
            message,
            style: context.appBodySmall,
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Réessayer'),
            ),
          ],
        ],
      ),
    );
  }
}
