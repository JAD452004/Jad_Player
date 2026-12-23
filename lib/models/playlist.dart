import 'package:equatable/equatable.dart';

class Playlist extends Equatable {
  final String id;
  final String name;
  final List<int> songIds;

  const Playlist({
    required this.id,
    required this.name,
    required this.songIds,
  });

  Playlist copyWith({String? name, List<int>? songIds}) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      songIds: songIds ?? this.songIds,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'songIds': songIds,
      };

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'] as String,
        name: json['name'] as String,
        songIds: (json['songIds'] as List).cast<int>(),
      );

  @override
  List<Object?> get props => [id, name, songIds];
}
