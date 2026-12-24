import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/permission_helper.dart';
import '../models/song.dart';
import '../services/library_service.dart';

final libraryServiceProvider = Provider<LibraryService>(
  (ref) => LibraryService(),
);

/// État de la bibliothèque : chargement / erreur / données.
sealed class LibraryState {
  const LibraryState();
}

class LibraryLoading extends LibraryState {
  const LibraryLoading();
}

class LibraryError extends LibraryState {
  final String message;

  const LibraryError(this.message);
}

class LibraryLoaded extends LibraryState {
  final List<Song> songs;

  const LibraryLoaded(this.songs);
}

class LibraryPermissionDenied extends LibraryState {
  const LibraryPermissionDenied();
}

/// Provider principal : scanne les chansons avec gestion permission.
final libraryProvider = FutureProvider<LibraryState>((ref) async {
  final granted = await PermissionHelper.requestAudioPermission();
  if (!granted) {
    return const LibraryPermissionDenied();
  }

  try {
    final service = ref.read(libraryServiceProvider);
    final songs = await service.scanSongs();
    return LibraryLoaded(songs);
  } catch (e) {
    return LibraryError('Erreur de scan : $e');
  }
});

enum LibrarySort { title, artist, album, dateAddedNewest, dateAddedOldest }

final librarySortProvider = StateProvider<LibrarySort>(
  (ref) => LibrarySort.title,
);

final librarySearchQueryProvider = StateProvider<String>((ref) => '');

int compareSongsBySort(Song a, Song b, LibrarySort sort) {
  switch (sort) {
    case LibrarySort.title:
      return a.displayTitle.toLowerCase().compareTo(
            b.displayTitle.toLowerCase(),
          );
    case LibrarySort.artist:
      final artistCompare = a.displayArtist.toLowerCase().compareTo(
            b.displayArtist.toLowerCase(),
          );
      return artistCompare != 0
          ? artistCompare
          : a.displayTitle.toLowerCase().compareTo(
              b.displayTitle.toLowerCase(),
            );
    case LibrarySort.album:
      final albumCompare = a.displayAlbum.toLowerCase().compareTo(
            b.displayAlbum.toLowerCase(),
          );
      return albumCompare != 0
          ? albumCompare
          : a.displayTitle.toLowerCase().compareTo(
              b.displayTitle.toLowerCase(),
            );
    case LibrarySort.dateAddedNewest:
      final dateCompare = (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0);
      return dateCompare != 0
          ? dateCompare
          : a.displayTitle.toLowerCase().compareTo(
              b.displayTitle.toLowerCase(),
            );
    case LibrarySort.dateAddedOldest:
      final dateCompare = (a.dateAdded ?? 0).compareTo(b.dateAdded ?? 0);
      return dateCompare != 0
          ? dateCompare
          : a.displayTitle.toLowerCase().compareTo(
              b.displayTitle.toLowerCase(),
            );
  }
}

List<Song> sortSongs(List<Song> songs, LibrarySort sort) =>
    List<Song>.of(songs)..sort((a, b) => compareSongsBySort(a, b, sort));

final filteredSongsProvider = Provider<List<Song>>((ref) {
  final state = ref.watch(libraryProvider).valueOrNull;
  if (state is! LibraryLoaded) return const [];

  final sort = ref.watch(librarySortProvider);
  final query = ref.watch(librarySearchQueryProvider).trim().toLowerCase();

  var songs = List<Song>.of(state.songs);

  if (query.isNotEmpty) {
    songs = songs.where((song) {
      return song.displayTitle.toLowerCase().contains(query) ||
          song.displayArtist.toLowerCase().contains(query) ||
          song.displayAlbum.toLowerCase().contains(query) ||
          (song.folderName?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  return sortSongs(songs, sort);
});
