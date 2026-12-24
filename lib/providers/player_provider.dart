import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart' show LoopMode, ProcessingState;

import '../models/player_state.dart';
import '../models/song.dart';
import '../services/audio_player_service.dart';
import 'history_provider.dart';

final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  final service = AudioPlayerService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final playerProvider =
    StateNotifierProvider<PlayerNotifier, PlayerState>((ref) {
  final notifier = PlayerNotifier(ref.read(audioPlayerServiceProvider));
  notifier.onSongStarted = (songId) {
    unawaited(ref.read(historyProvider.notifier).add(songId));
  };
  return notifier;
});

class PlayerNotifier extends StateNotifier<PlayerState> {
  final AudioPlayerService _service;
  void Function(int songId)? onSongStarted;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription? _stateSub;
  StreamSubscription<int?>? _indexSub;

  PlayerNotifier(this._service) : super(const PlayerState()) {
    _listen();
  }

  void _listen() {
    _posSub = _service.positionStream.listen((position) {
      state = state.copyWith(position: position);
    });
    _durSub = _service.durationStream.listen((duration) {
      state = state.copyWith(duration: duration ?? Duration.zero);
    });
    _playingSub = _service.playingStream.listen((isPlaying) {
      state = state.copyWith(isPlaying: isPlaying);
    });
    _indexSub = _service.currentIndexStream.listen((index) {
      if (index != null) state = state.copyWith(currentIndex: index);
    });
    _stateSub = _service.playerStateStream.listen((playerState) {
      final loading = playerState.processingState == ProcessingState.loading ||
          playerState.processingState == ProcessingState.buffering;
      state = state.copyWith(isLoading: loading);

      if (playerState.processingState == ProcessingState.completed &&
          state.repeatMode == RepeatMode.off) {
        state = state.copyWith(isPlaying: false, position: Duration.zero);
      }
    });
  }

  Future<void> playQueue(List<Song> songs, int startIndex) async {
    if (songs.isEmpty) return;
    state = state.copyWith(
      queue: songs,
      currentIndex: startIndex,
      isLoading: true,
      position: Duration.zero,
      duration: Duration.zero,
    );
    try {
      await _service.play(songs, startIndex);
      onSongStarted?.call(songs[startIndex].id);
    } catch (_) {
      state = state.copyWith(isLoading: false, isPlaying: false);
      rethrow;
    }
  }

  Future<void> togglePlayPause() => _service.togglePlayPause();

  Future<void> next() => _service.next();

  Future<void> previous() => _service.previous();

  Future<void> seek(Duration position) => _service.seek(position);

  Future<void> setVolume(double volume) async {
    await _service.setVolume(volume);
    state = state.copyWith(volume: volume);
  }

  Future<void> clearPlaybackForDeletedSong(int songId) async {
    if (state.currentSong?.id != songId) return;
    await _service.stop();
    if (!mounted) return;
    state = state.copyWith(
      queue: const [],
      currentIndex: -1,
      isPlaying: false,
      isLoading: false,
      position: Duration.zero,
      duration: Duration.zero,
    );
  }

  Future<void> toggleShuffle() async {
    final enabled = !state.shuffleEnabled;
    await _service.setShuffle(enabled);
    state = state.copyWith(shuffleEnabled: enabled);
  }

  Future<void> cycleRepeatMode() async {
    final nextMode = switch (state.repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    await _service.setLoopMode(_mapLoop(nextMode));
    state = state.copyWith(repeatMode: nextMode);
  }

  LoopMode _mapLoop(RepeatMode mode) {
    switch (mode) {
      case RepeatMode.off:
        return LoopMode.off;
      case RepeatMode.all:
        return LoopMode.all;
      case RepeatMode.one:
        return LoopMode.one;
    }
  }

  @override
  void dispose() {
    unawaited(_posSub?.cancel());
    unawaited(_durSub?.cancel());
    unawaited(_playingSub?.cancel());
    unawaited(_stateSub?.cancel());
    unawaited(_indexSub?.cancel());
    super.dispose();
  }
}
