import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'player_provider.dart';

enum SleepTimerMode { off, duration, endOfTrack }

class SleepTimerState {
  final SleepTimerMode mode;
  final DateTime? endsAt;
  final Duration remaining;
  final bool didExpire;

  const SleepTimerState({
    this.mode = SleepTimerMode.off,
    this.endsAt,
    this.remaining = Duration.zero,
    this.didExpire = false,
  });

  bool get isActive => mode != SleepTimerMode.off;

  SleepTimerState copyWith({
    SleepTimerMode? mode,
    DateTime? endsAt,
    Duration? remaining,
    bool? didExpire,
  }) {
    return SleepTimerState(
      mode: mode ?? this.mode,
      endsAt: endsAt ?? this.endsAt,
      remaining: remaining ?? this.remaining,
      didExpire: didExpire ?? this.didExpire,
    );
  }
}

final sleepTimerProvider =
    StateNotifierProvider<SleepTimerNotifier, SleepTimerState>(
  (ref) => SleepTimerNotifier(ref),
);

class SleepTimerNotifier extends StateNotifier<SleepTimerState> {
  final Ref _ref;
  Timer? _ticker;
  ProviderSubscription? _playerSubscription;

  SleepTimerNotifier(this._ref) : super(const SleepTimerState());

  void setDuration(Duration duration) {
    _cancelInternal();
    state = SleepTimerState(
      mode: SleepTimerMode.duration,
      endsAt: DateTime.now().add(duration),
      remaining: duration,
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final endsAt = state.endsAt;
      if (endsAt == null) return;
      final remaining = endsAt.difference(DateTime.now());
      if (remaining.inSeconds <= 0) {
        unawaited(_expire());
      } else {
        state = state.copyWith(remaining: remaining);
      }
    });
  }

  void setEndOfTrack() {
    _cancelInternal();
    state = const SleepTimerState(mode: SleepTimerMode.endOfTrack);
    _playerSubscription = _ref.listen(playerProvider, (previous, next) {
      final isAtEnd = next.duration > Duration.zero &&
          next.position >= next.duration - const Duration(milliseconds: 500);
      if (isAtEnd && next.isPlaying) {
        unawaited(_expire());
      }
    });
  }

  void cancel() {
    _cancelInternal();
    state = const SleepTimerState();
  }

  void _cancelInternal() {
    _ticker?.cancel();
    _ticker = null;
    _playerSubscription?.close();
    _playerSubscription = null;
  }

  Future<void> _expire() async {
    if (!state.isActive) return;
    _cancelInternal();
    try {
      if (_ref.read(playerProvider).isPlaying) {
        await _ref.read(playerProvider.notifier).togglePlayPause();
      }
    } finally {
      state = const SleepTimerState(didExpire: true);
    }
  }

  @override
  void dispose() {
    _cancelInternal();
    super.dispose();
  }
}
