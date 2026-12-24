import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/storage_service.dart';
import 'favorites_provider.dart';

class HistoryEntry {
  final int songId;
  final DateTime playedAt;

  const HistoryEntry({required this.songId, required this.playedAt});

  Map<String, dynamic> toJson() => {
        'songId': songId,
        'playedAt': playedAt.millisecondsSinceEpoch,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        songId: json['songId'] as int,
        playedAt: DateTime.fromMillisecondsSinceEpoch(json['playedAt'] as int),
      );
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, List<HistoryEntry>>(
  (ref) => HistoryNotifier(ref.read(storageServiceProvider)),
);

class HistoryNotifier extends StateNotifier<List<HistoryEntry>> {
  final StorageService _storage;
  late final Future<void> _loaded;

  HistoryNotifier(this._storage) : super([]) {
    _loaded = _load();
  }

  Future<void> _load() async {
    final rawEntries = await _storage.loadHistory();
    final entries = rawEntries.map(HistoryEntry.fromJson).toList()
      ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    final seenSongIds = <int>{};
    state = entries
        .where((entry) => seenSongIds.add(entry.songId))
        .take(100)
        .toList();
  }

  Future<void> _persist() =>
      _storage.saveHistory(state.map((entry) => entry.toJson()).toList());

  Future<void> add(int songId) async {
    await _loaded;
    final updated = [
      HistoryEntry(songId: songId, playedAt: DateTime.now()),
      ...state.where((entry) => entry.songId != songId),
    ];
    state = updated.take(100).toList();
    await _persist();
  }

  Future<void> clear() async {
    await _loaded;
    state = [];
    await _persist();
  }

  Future<void> removeSong(int songId) async {
    await _loaded;
    state = state.where((entry) => entry.songId != songId).toList();
    await _persist();
  }
}
