import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/storage_service.dart';

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, Set<int>>(
  (ref) => FavoritesNotifier(ref.read(storageServiceProvider)),
);

class FavoritesNotifier extends StateNotifier<Set<int>> {
  final StorageService _storage;
  late final Future<void> _loaded;

  FavoritesNotifier(this._storage) : super({}) {
    _loaded = _load();
  }

  Future<void> _load() async {
    state = await _storage.loadFavorites();
  }

  Future<void> toggle(int songId) async {
    await _loaded;
    final next = Set<int>.of(state);
    if (!next.add(songId)) next.remove(songId);
    state = next;
    await _storage.saveFavorites(next);
  }

  bool isFavorite(int songId) => state.contains(songId);
}
