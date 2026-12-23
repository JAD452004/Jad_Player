import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/playlist.dart';

class StorageService {
  static const _favoritesKey = 'jad_favorites_ids';
  static const _playlistsKey = 'jad_playlists';
  static const _historyKey = 'jad_history';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<Set<int>> loadFavorites() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_favoritesKey);
    if (raw == null || raw.isEmpty) return {};

    try {
      return (jsonDecode(raw) as List).cast<int>().toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> saveFavorites(Set<int> ids) async {
    final prefs = await _prefs;
    await prefs.setString(_favoritesKey, jsonEncode(ids.toList()));
  }

  Future<List<Playlist>> loadPlaylists() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_playlistsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((item) => Playlist.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaylists(List<Playlist> playlists) async {
    final prefs = await _prefs;
    final raw =
        jsonEncode(playlists.map((playlist) => playlist.toJson()).toList());
    await prefs.setString(_playlistsKey, raw);
  }

  Future<List<Map<String, dynamic>>> loadHistory() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final entries = jsonDecode(raw) as List;
      return entries
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<Map<String, dynamic>> entries) async {
    final prefs = await _prefs;
    await prefs.setString(_historyKey, jsonEncode(entries));
  }
}
