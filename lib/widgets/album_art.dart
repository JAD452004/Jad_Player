import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/theme/app_colors.dart';

/// Affiche la pochette d'un album via on_audio_query, avec fallback note.
class AlbumArt extends StatelessWidget {
  final int? albumId;
  final int? songId;
  final double size;
  final double radius;

  const AlbumArt({
    super.key,
    this.albumId,
    this.songId,
    this.size = 48,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: albumId == null && songId == null
            ? _fallback(context)
            : QueryArtworkWidget(
                id: songId ?? albumId!,
                type: songId != null ? ArtworkType.AUDIO : ArtworkType.ALBUM,
                artworkFit: BoxFit.cover,
                artworkWidth: size,
                artworkHeight: size,
                nullArtworkWidget: _fallback(context),
                artworkBorder: BorderRadius.circular(radius),
              ),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    return Container(
      color: context.appSurface,
      alignment: Alignment.center,
      child: Icon(
        Icons.music_note,
        color: AppColors.primary,
        size: size * 0.5,
      ),
    );
  }
}
