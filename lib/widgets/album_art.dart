import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Affiche la pochette déjà chargée par la bibliothèque, sans refaire de
/// requête native à chaque apparition d'une ligne dans la liste.
class AlbumArt extends StatelessWidget {
  final String? artworkUri;
  final double size;
  final double radius;

  const AlbumArt({
    super.key,
    this.artworkUri,
    this.size = 48,
    this.radius = 8,
  });

  static const _maxCachedArtworkBytes = 64;
  static final LinkedHashMap<String, Uint8List> _artworkBytes =
      LinkedHashMap<String, Uint8List>();

  static Uint8List? _bytesFor(String uri) {
    final cached = _artworkBytes.remove(uri);
    if (cached != null) {
      _artworkBytes[uri] = cached;
      return cached;
    }

    try {
      final data = Uri.parse(uri).data;
      if (data == null) return null;
      final bytes = data.contentAsBytes();
      if (bytes.isEmpty) return null;
      _artworkBytes[uri] = bytes;
      if (_artworkBytes.length > _maxCachedArtworkBytes) {
        _artworkBytes.remove(_artworkBytes.keys.first);
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uri = artworkUri;
    final bytes = uri == null ? null : _bytesFor(uri);
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheSize = (size * devicePixelRatio).round();

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: bytes == null
            ? _fallback(context)
            : Image.memory(
                bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                cacheWidth: cacheSize,
                cacheHeight: cacheSize,
                errorBuilder: (_, __, ___) => _fallback(context),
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
