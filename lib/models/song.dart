import 'package:equatable/equatable.dart';

class Song extends Equatable {
  final int id;
  final String title;
  final String artist;
  final String album;
  final String? albumArtUri;
  final int? albumId;
  final String uri;
  final String? data;
  final Duration duration;
  final int? trackNumber;
  final int? year;
  final int? dateAdded;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtUri,
    this.albumId,
    required this.uri,
    required this.data,
    required this.duration,
    this.trackNumber,
    this.year,
    this.dateAdded,
  });

  String get displayArtist =>
      (artist.isEmpty || artist == '<unknown>') ? 'Artiste inconnu' : artist;
  String get displayAlbum =>
      (album.isEmpty || album == '<unknown>') ? 'Album inconnu' : album;
  String get displayTitle => title.isEmpty ? 'Titre inconnu' : title;

  String? get folderName {
    final path = data?.trim();
    if (path == null || path.isEmpty) return null;

    final parts = path.replaceAll('\\', '/').split('/');
    if (parts.length < 2) return null;

    final folder = parts[parts.length - 2].trim();
    if (folder.isEmpty || folder == '.' || folder == '..') return null;
    return folder;
  }

  @override
  List<Object?> get props => [id, title, artist, album, albumId, uri, duration];
}
