import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/song.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/sleep_timer_provider.dart';
import '../../widgets/album_art.dart';
import '../../widgets/audio_loading_indicator.dart';
import '../../widgets/brand_header.dart';
import '../../widgets/smooth_content_switcher.dart';
import '../favorites/favorites_screen.dart';
import '../history/history_screen.dart';
import '../main_shell.dart';
import '../player/player_screen.dart';
import '../playlists/playlist_detail_screen.dart';
import '../search/search_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    final shouldShow = _scrollController.hasClients &&
        _scrollController.offset > 180;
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
    ref.listen(sleepTimerProvider, (previous, next) {
      if (next.didExpire && previous?.didExpire != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Minuteur terminé. Lecture mise en pause.'),
          ),
        );
      }
    });

    final libraryState = ref.watch(libraryProvider);
    final library = libraryState.valueOrNull;
    final songs = library is LibraryLoaded ? library.songs : const <Song>[];
    final songsById = {for (final song in songs) song.id: song};
    final history = ref.watch(historyProvider);
    final recentlyPlayed = history
        .map((entry) => songsById[entry.songId])
        .whereType<Song>()
        .toList();
    final recentSongs = recentlyPlayed.isNotEmpty
        ? recentlyPlayed
        : songs.take(10).toList();
    final playlists = ref.watch(playlistsProvider);
    final favoriteCount = ref.watch(favoritesProvider).length;

    return SmoothContentSwitcher(
      child: libraryState.isLoading
          ? const SafeArea(
              key: ValueKey('home-audio-loading'),
              bottom: false,
              child: Center(child: AudioLoadingIndicator()),
            )
          : SafeArea(
              key: const ValueKey('home-content'),
              bottom: false,
              child: Stack(
                children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenPadding,
              12,
              AppConstants.screenPadding,
              140,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const BrandHeader(
                  showActions: false,
                  showSearchAction: false,
                ),
                const SizedBox(height: 20),
                _HomeSearchField(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SearchScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _SectionHeader(
                  title: recentlyPlayed.isEmpty
                      ? 'Ta musique'
                      : 'Récemment écoutés',
                  actionLabel: recentlyPlayed.isEmpty ? 'Tout voir' : 'Historique',
                  onAction: () {
                    if (recentlyPlayed.isEmpty) {
                      _openTab(context, 1);
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const HistoryScreen(),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (recentSongs.isEmpty)
                  const _EmptyRecentSongs()
                else
                  SizedBox(
                    height: 174,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recentSongs.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) => _RecentSongCard(
                        song: recentSongs[index],
                        onTap: () => PlayerScreen.openForQueue(
                          context,
                          ref,
                          recentSongs,
                          index,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                _SectionHeader(
                  title: 'Tes playlists',
                  actionLabel: 'Tout voir',
                  onAction: () => _openTab(context, 2),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.queue_music_rounded,
                        title: playlists.isEmpty
                            ? 'Mes playlists'
                            : playlists.first.name,
                        subtitle: playlists.isEmpty
                            ? 'Créer une playlist'
                            : DurationFormatter.songsCount(
                                playlists.first.songIds.length,
                              ),
                        iconColor: AppColors.primary,
                        onTap: () {
                          if (playlists.isEmpty) {
                            _openTab(context, 2);
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PlaylistDetailScreen(
                                playlistId: playlists.first.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.favorite_rounded,
                        title: 'Favoris',
                        subtitle: DurationFormatter.songsCount(favoriteCount),
                        iconColor: AppColors.accentRed,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FavoritesScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ]),
            ),
          ),
            ],
          ),
          if (_showScrollToTop)
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: 'home-scroll-to-top',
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
    );
  }

  void _openTab(BuildContext context, int index) {
    context.findAncestorStateOfType<MainShellState>()?.setTab(index);
  }
}

class _HomeSearchField extends StatelessWidget {
  const _HomeSearchField({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: context.appDivider),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: AppColors.primary),
              const SizedBox(width: 12),
              Text('Rechercher un titre...', style: context.appBodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.headlineMedium)),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(actionLabel),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentSongCard extends StatelessWidget {
  const _RecentSongCard({required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AlbumArt(artworkUri: song.albumArtUri, size: 116, radius: 14),
            const SizedBox(height: 7),
            Text(
              song.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleMedium.copyWith(fontSize: 13),
            ),
            Text(
              song.displayArtist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.appBodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.appDivider),
          ),
          child: Row(
            children: [
              Icon(icon, size: 30, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appBodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRecentSongs extends StatelessWidget {
  const _EmptyRecentSongs();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 128,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appDivider),
      ),
      child: Text(
        'Aucune chanson trouvée sur cet appareil.',
        style: context.appBodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}
