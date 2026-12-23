import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import '../models/song.dart';

class AudioPlayerService {
  final AudioPlayer _player = AudioPlayer();

  AudioPlayer get player => _player;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get playingStream => _player.playingStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  /// Charge une file de lecture et démarre à l'index donné.
  Future<void> play(List<Song> songs, int startIndex) async {
    if (songs.isEmpty) return;
    if (startIndex < 0 || startIndex >= songs.length) {
      throw RangeError.index(startIndex, songs, 'startIndex');
    }

    final artUriByAlbum = <String, Future<Uri?>>{};
    final sources = await Future.wait(songs.map((song) async {
      final artKey = song.albumId == null
          ? 'song-${song.id}'
          : 'album-${song.albumId}';
      final artFuture = artUriByAlbum.putIfAbsent(
        artKey,
        () => _notificationArtworkUri(song, artKey),
      );
      return AudioSource.uri(
        Uri.parse(song.uri),
        tag: MediaItem(
          id: song.id.toString(),
          album: song.displayAlbum,
          title: song.displayTitle,
          artist: song.displayArtist,
          duration: song.duration,
          artUri: await artFuture,
        ),
      );
    }));

    await _player.setAudioSource(
      ConcatenatingAudioSource(children: sources),
      initialIndex: startIndex,
      initialPosition: Duration.zero,
    );
    unawaited(_player.play());
  }

  Future<Uri?> _notificationArtworkUri(Song song, String artKey) async {
    final encodedArtwork = song.albumArtUri;
    if (encodedArtwork == null || encodedArtwork.isEmpty) return null;

    try {
      final sourceUri = Uri.parse(encodedArtwork);
      if (sourceUri.scheme == 'file' &&
          await File.fromUri(sourceUri).exists()) {
        return sourceUri;
      }

      final bytes = sourceUri.data?.contentAsBytes();
      if (bytes == null || bytes.isEmpty) return null;

      final supportDirectory = await getApplicationSupportDirectory();
      final artworkDirectory = Directory(
        '${supportDirectory.path}${Platform.pathSeparator}media_artwork',
      );
      await artworkDirectory.create(recursive: true);
      final artworkFile = File(
        '${artworkDirectory.path}${Platform.pathSeparator}$artKey.jpg',
      );
      if (!await artworkFile.exists()) {
        await artworkFile.writeAsBytes(bytes, flush: true);
      }
      return artworkFile.uri;
    } catch (_) {
      return null;
    }
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> next() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    }
  }

  Future<void> previous() async {
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
    }
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setVolume(double volume) => _player.setVolume(volume);

  Future<void> setShuffle(bool enabled) async {
    await _player.setShuffleModeEnabled(enabled);
    if (enabled) await _player.shuffle();
  }

  Future<void> setLoopMode(LoopMode mode) => _player.setLoopMode(mode);

  Future<void> stop() => _player.stop();

  Future<void> dispose() => _player.dispose();
}
