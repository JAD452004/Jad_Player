import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/player_provider.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/mini_player.dart';
import 'home/home_screen.dart';
import 'library/library_screen.dart';
import 'player/player_screen.dart';
import 'playlists/playlists_screen.dart';
import 'settings/settings_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => MainShellState();
}

class MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  static const List<Widget> _screens = [
    HomeScreen(),
    LibraryScreen(),
    PlaylistsScreen(),
    SettingsScreen(),
  ];

  void setTab(int index) {
    if (index < 0 || index >= _screens.length) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final hasSong = ref.watch(playerProvider.select((state) => state.hasSong));

    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasSong)
            MiniPlayer(
              onTap: () => PlayerScreen.open(context),
            ),
          JadBottomNavBar(currentIndex: _index, onTap: setTab),
        ],
      ),
    );
  }
}
