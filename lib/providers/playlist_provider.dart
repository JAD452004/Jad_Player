import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/playlist.dart';
import '../services/storage_service.dart';
import 'favorites_provider.dart';

final playlistsProvider =
    StateNotifierProvider<PlaylistsNotifier, List<Playlist>>(
  (ref) => PlaylistsNotifier(ref.read(storageServiceProvider)),
);

class PlaylistsNotifier extends StateNotifier<List<Playlist>> {
  final StorageService _storage;
  late final Future<void> _loaded;

  PlaylistsNotifier(this._storage) : super([]) {
    _loaded = _load();
  }

  Future<void> _load() async {
    state = await _storage.loadPlaylists();
  }

  Future<void> _persist() => _storage.savePlaylists(state);

  Future<Playlist> create(String name) async {
    await _loaded;
    final playlist = Playlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      songIds: const [],
    );
    state = [...state, playlist];
    await _persist();
    return playlist;
  }

  Future<void> rename(String id, String newName) async {
    await _loaded;
    state = state
        .map((playlist) => playlist.id == id
            ? playlist.copyWith(name: newName.trim())
            : playlist)
        .toList();
    await _persist();
  }

  Future<void> delete(String id) async {
    await _loaded;
    state = state.where((playlist) => playlist.id != id).toList();
    await _persist();
  }

  Future<void> addSong(String playlistId, int songId) async {
    await _loaded;
    state = state.map((playlist) {
      if (playlist.id != playlistId || playlist.songIds.contains(songId)) {
        return playlist;
      }
      return playlist.copyWith(songIds: [...playlist.songIds, songId]);
    }).toList();
    await _persist();
  }

  Future<void> removeSong(String playlistId, int songId) async {
    await _loaded;
    state = state.map((playlist) {
      if (playlist.id != playlistId) return playlist;
      return playlist.copyWith(
        songIds: playlist.songIds.where((id) => id != songId).toList(),
      );
    }).toList();
    await _persist();
  }
}
