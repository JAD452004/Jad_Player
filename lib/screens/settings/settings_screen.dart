import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/background_image_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/sleep_timer_provider.dart';
import '../../providers/theme_mode_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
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
    final timer = ref.watch(sleepTimerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final backgroundImagePath = ref.watch(backgroundImageProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: Stack(
        children: [
          ListView(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.screenPadding,
            ),
            children: [
          const SizedBox(height: 8),
          const _SectionTitle('LECTURE'),
          _SettingsTile(
            icon: Icons.bedtime_outlined,
            title: 'Minuteur d’arrêt',
            subtitle: _timerLabel(timer),
            onTap: () => _showSleepTimerSheet(context, ref),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('APPARENCE'),
          _AppearanceTile(
            isLightMode: themeMode == ThemeMode.light,
            onChanged: (isLightMode) => ref
                .read(themeModeProvider.notifier)
                .setMode(isLightMode ? ThemeMode.light : ThemeMode.dark),
          ),
          const SizedBox(height: 8),
          _SettingsTile(
            icon: Icons.wallpaper_outlined,
            title: 'Fond d’écran',
            subtitle: backgroundImagePath == null
                ? 'Choisir une image personnelle'
                : 'Image de fond sélectionnée',
            onTap: () => _chooseBackgroundImage(context, ref),
          ),
          if (backgroundImagePath != null)
            _SettingsTile(
              icon: Icons.image_not_supported_outlined,
              title: 'Retirer le fond personnalisé',
              subtitle: 'Revenir au fond uni',
              onTap: () => ref.read(backgroundImageProvider.notifier).clear(),
            ),
          const SizedBox(height: 24),
          const _SectionTitle('À PROPOS'),
          const _SettingsTile(
            icon: Icons.info_outline,
            title: 'Version',
            subtitle: '1.0.0',
          ),
          const _SettingsTile(
            icon: Icons.music_note,
            title: AppConstants.appName,
            subtitle: AppConstants.appSlogan,
          ),
          const _SettingsTile(
            icon: Icons.person_outline,
            title: 'Développeur',
            subtitle: 'JAD',
          ),
          const SizedBox(height: 24),
          const _SectionTitle('DONNÉES'),
          _SettingsTile(
            icon: Icons.delete_outline,
            title: 'Réinitialiser les données',
            subtitle: 'Favoris, playlists et historique',
            onTap: () => _confirmReset(context, ref),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('INFORMATIONS'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.appDivider.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  color: context.appTextSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Vos données restent sur votre téléphone. Aucune connexion Internet requise.',
                    style: context.appBodySmall,
                  ),
                ),
              ],
            ),
          ),
              const SizedBox(height: 32),
            ],
          ),
          if (_showScrollToTop)
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: 'settings-scroll-to-top',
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
    );
  }

  String _timerLabel(SleepTimerState timer) {
    if (!timer.isActive) return 'Désactivé';
    if (timer.mode == SleepTimerMode.endOfTrack) {
      return 'Fin de la chanson en cours';
    }
    final minutes = timer.remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = timer.remaining.inSeconds.remainder(60).toString().padLeft(
          2,
          '0',
        );
    return 'Arrêt dans $minutes:$seconds';
  }

  Future<void> _chooseBackgroundImage(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      final path = await const MethodChannel('com.jad.player/background')
          .invokeMethod<String>('pickBackgroundImage');
      if (path == null || !context.mounted) return;
      await ref.read(backgroundImageProvider.notifier).setPath(path);
    } on PlatformException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de charger cette image.')),
      );
    }
  }

  Future<void> _showSleepTimerSheet(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(sleepTimerProvider.notifier);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.appSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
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
            const Text('Minuteur d’arrêt', style: AppTextStyles.titleLarge),
            const SizedBox(height: 8),
            _SleepOption('15 minutes', () {
              notifier.setDuration(const Duration(minutes: 15));
              Navigator.pop(sheetContext);
            }),
            _SleepOption('30 minutes', () {
              notifier.setDuration(const Duration(minutes: 30));
              Navigator.pop(sheetContext);
            }),
            _SleepOption('45 minutes', () {
              notifier.setDuration(const Duration(minutes: 45));
              Navigator.pop(sheetContext);
            }),
            _SleepOption('60 minutes', () {
              notifier.setDuration(const Duration(minutes: 60));
              Navigator.pop(sheetContext);
            }),
            _SleepOption('Fin de la chanson en cours', () {
              notifier.setEndOfTrack();
              Navigator.pop(sheetContext);
            }),
            _SleepOption('Désactivé', () {
              notifier.cancel();
              Navigator.pop(sheetContext);
            }),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Réinitialiser les données ?'),
        content: const Text(
          'Favoris, playlists et historique seront supprimés définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Réinitialiser',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final favoritesNotifier = ref.read(favoritesProvider.notifier);
    for (final songId in ref.read(favoritesProvider).toList()) {
      await favoritesNotifier.toggle(songId);
    }
    final playlistsNotifier = ref.read(playlistsProvider.notifier);
    for (final playlist in ref.read(playlistsProvider).toList()) {
      await playlistsNotifier.delete(playlist.id);
    }
    await ref.read(historyProvider.notifier).clear();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Données réinitialisées')),
      );
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text,
        style: context.appBodySmall.copyWith(
          color: context.appTextTertiary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.appSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: context.appDivider.withValues(alpha: 0.7),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.titleMedium),
                      const SizedBox(height: 2),
                      Text(subtitle, style: context.appBodySmall),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(
                    Icons.chevron_right,
                    color: context.appTextSecondary,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceTile extends StatelessWidget {
  const _AppearanceTile({
    required this.isLightMode,
    required this.onChanged,
  });

  final bool isLightMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appDivider.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Icon(
            isLightMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mode d’affichage',
                  style: AppTextStyles.titleMedium,
                ),
                Text(
                  isLightMode ? 'Jour' : 'Nuit',
                  style: context.appBodySmall,
                ),
              ],
            ),
          ),
          Switch(value: isLightMode, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SleepOption extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SleepOption(this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label, style: AppTextStyles.bodyLarge),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
    );
  }
}
