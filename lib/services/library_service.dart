import 'package:flutter/services.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../models/song.dart';

class LibraryService {
  final OnAudioQuery _query = OnAudioQuery();
  static const _deleteChannel = MethodChannel('com.jad.player/library');

  Future<bool> deleteSong(int songId) async {
    final deleted = await _deleteChannel.invokeMethod<bool>(
      'deleteSong',
      {'songId': songId},
    );
    return deleted ?? false;
  }

  Future<List<Song>> scanSongs() async {
    final raw = await _query.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    final sampleSongByAlbum = <int, int>{};
    for (final song in raw) {
      final albumId = song.albumId;
      if (albumId != null) sampleSongByAlbum.putIfAbsent(albumId, () => song.id);
    }

    final artworkEntries = await Future.wait(
      sampleSongByAlbum.entries.map((entry) async {
        final artUri = await getArtUri(entry.key, entry.value);
        return MapEntry(entry.key, artUri?.toString());
      }),
    );
    final artworkByAlbum = Map<int, String?>.fromEntries(artworkEntries);
    final artworkBySong = <int, String?>{};
    final songsWithoutAlbum = raw.where((song) => song.albumId == null);
    final songArtworkEntries = await Future.wait(
      songsWithoutAlbum.map((song) async {
        final artUri = await getArtUri(null, song.id);
        return MapEntry(song.id, artUri?.toString());
      }),
    );
    artworkBySong.addEntries(songArtworkEntries);

    return raw
        .map(
          (model) => _toSong(
            model,
            model.albumId == null
                ? artworkBySong[model.id]
                : artworkByAlbum[model.albumId],
          ),
        )
        .toList();
  }

  Song _toSong(SongModel m, String? albumArtUri) {
    return Song(
      id: m.id,
      title: m.title,
      artist: m.artist ?? '<unknown>',
      album: m.album ?? '<unknown>',
      albumArtUri: albumArtUri,
      albumId: m.albumId,
      uri: m.uri ?? '',
      data: m.data,
      duration: Duration(milliseconds: m.duration ?? 0),
      trackNumber: m.track,
      year: null,
      dateAdded: m.dateAdded,
    );
  }

  /// Retourne une URI de données contenant la pochette de l'album.
  /// Utilisé plus tard par la UI (étape 5).
  Future<Uri?> getArtUri(int? albumId, int songId) async {
    try {
      final albumArtwork = albumId == null
          ? null
          : await _query.queryArtwork(
              albumId,
              ArtworkType.ALBUM,
              format: ArtworkFormat.JPEG,
            );
      final artwork = albumArtwork ??
          await _query.queryArtwork(
            songId,
            ArtworkType.AUDIO,
            format: ArtworkFormat.JPEG,
          );
      if (artwork == null) return null;
      return Uri.dataFromBytes(artwork, mimeType: 'image/jpeg');
    } catch (_) {
      return null;
    }
  }
}
