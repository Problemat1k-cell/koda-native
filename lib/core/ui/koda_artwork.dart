import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/models/koda_models.dart';
import '../../data/services/koda_api.dart';
import '../../state/koda_store.dart';
import '../theme/koda_theme.dart';
import 'koda_icons.dart';
import 'koda_surface.dart';
import 'koda_wave_ribbon.dart';

const Map<String, String> kKodaImageHeaders = {
  'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
  'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
};

String optimizeArtworkUrl(String url, double logicalSize) {
  if (!url.startsWith('http')) return url;
  if (logicalSize <= 84) {
    if (url.contains('avatars.yandex.net') && url.contains('/400x400')) {
      return url.replaceAll('/400x400', '/200x200');
    }
    if (url.contains('dzcdn.net') && url.contains('500x500')) {
      return url.replaceAll('500x500', '250x250');
    }
    if (url.contains('mzstatic.com') && url.contains('600x600bb')) {
      return url.replaceAll('600x600bb', '200x200bb');
    }
  }
  return url;
}

class KodaSmartImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final int? memCacheWidth;
  final Widget? placeholder;

  static final Map<String, Uint8List> _memCache = {};

  const KodaSmartImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
    this.placeholder,
  });

  static Uint8List? _decode(String uri) {
    final hit = _memCache[uri];
    if (hit != null) return hit;
    final idx = uri.indexOf(',');
    if (idx == -1) return null;
    try {
      final bytes = base64Decode(uri.substring(idx + 1));
      if (_memCache.length > 24) _memCache.clear();
      _memCache[uri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image')) {
      final bytes = _decode(source);
      if (bytes != null) {
        return Image.memory(bytes, fit: fit, gaplessPlayback: true, cacheWidth: memCacheWidth);
      }
      return placeholder ?? const SizedBox.shrink();
    }
    if (source.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: source,
        httpHeaders: kKodaImageHeaders,
        fit: fit,
        memCacheWidth: memCacheWidth,
        fadeInDuration: const Duration(milliseconds: 100),
        placeholder: (_, __) => placeholder ?? const SizedBox.shrink(),
        errorWidget: (_, __, ___) => placeholder ?? const SizedBox.shrink(),
      );
    }
    return placeholder ?? const SizedBox.shrink();
  }
}

class KodaCoverArt extends StatefulWidget {
  final String url;
  final double size;
  final double radius;
  final String? fallbackArtist;
  final String? fallbackTitle;

  const KodaCoverArt({
    super.key,
    required this.url,
    this.size = 50,
    this.radius = 12,
    this.fallbackArtist,
    this.fallbackTitle,
  });

  @override
  State<KodaCoverArt> createState() => _KodaCoverArtState();
}

class _KodaCoverArtState extends State<KodaCoverArt> {
  static final KodaApiClient _api = KodaApiClient();
  String? _resolved;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant KodaCoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.fallbackArtist != widget.fallbackArtist ||
        oldWidget.fallbackTitle != widget.fallbackTitle) {
      _resolved = null;
      _attempted = false;
      _sync();
    }
  }

  void _sync() {
    if (!widget.url.startsWith('http')) {
      final a = widget.fallbackArtist ?? '';
      final t = widget.fallbackTitle ?? '';
      if (a.isNotEmpty || t.isNotEmpty) {
        final hit = KodaApiClient.cachedCover(a, t);
        if (hit != null && hit.startsWith('http')) {
          _resolved = hit;
        } else {
          _fetchFallback();
        }
      }
    }
  }

  Future<void> _fetchFallback() async {
    if (_attempted) return;
    final a = widget.fallbackArtist ?? '';
    final t = widget.fallbackTitle ?? '';
    if (a.isEmpty && t.isEmpty) return;
    _attempted = true;
    final found = await _api.resolveTrackCover(a, t);
    if (mounted && found != null && found.startsWith('http')) {
      setState(() => _resolved = found);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final raw = (_resolved != null && _resolved!.startsWith('http')) ? _resolved! : widget.url;
    final effective = optimizeArtworkUrl(raw, widget.size);
    final cachePx = (widget.size * 2.1).round().clamp(110, 720);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: p.surface2,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(color: p.border, width: 0.7),
        ),
        child: effective.startsWith('http')
            ? CachedNetworkImage(
                imageUrl: effective,
                httpHeaders: kKodaImageHeaders,
                fit: BoxFit.cover,
                memCacheWidth: cachePx,
                memCacheHeight: cachePx,
                fadeInDuration: const Duration(milliseconds: 95),
                placeholder: (_, __) => _placeholder(p),
                errorWidget: (_, __, ___) {
                  if (!_attempted && _resolved == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchFallback());
                  }
                  return _placeholder(p);
                },
              )
            : _placeholder(p),
      ),
    );
  }

  Widget _placeholder(KodaPalette p) {
    return Center(
      child: KodaVectorIcon(
        KodaIcon.musicNote,
        size: (widget.size * 0.38).clamp(14.0, 44.0),
        color: p.text3,
        strokeWidth: 1.6,
      ),
    );
  }
}

String _providerShortBadge(String provider) => switch (provider) {
      'vk' => 'VK',
      'youtube' => 'YT',
      'soundcloud' => 'SC',
      'deezer' => 'DZ',
      'itunes' => 'AM',
      'yandex' => 'YM',
      _ => '',
    };

class KodaTrackRow extends StatelessWidget {
  final KodaTrack track;
  final KodaStore store;
  final VoidCallback onTap;
  final VoidCallback? onMore;
  final int? rank;
  final bool showReason;
  final bool showProvider;

  const KodaTrackRow({
    super.key,
    required this.track,
    required this.store,
    required this.onTap,
    this.onMore,
    this.rank,
    this.showReason = false,
    this.showProvider = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cur = store.currentTrack;
    final isCurrent = cur != null && cur.trackKey == track.trackKey;
    final liked = store.isLiked(track);
    final saved = store.isOfflineSaved(track);
    final downloading = store.isDownloading(track);
    final provTag = showProvider ? _providerShortBadge(track.provider) : '';

    return KodaTapScale(
      scale: 0.985,
      onTap: onTap,
      onLongPress: onMore,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: isCurrent ? p.surface2.withValues(alpha: 0.78) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            if (rank != null) ...[
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: KodaType.monoStyle(
                    rank == 1 ? p.lime : p.text3,
                    size: 12.5,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Stack(
              alignment: Alignment.center,
              children: [
                KodaCoverArt(
                  url: track.cover,
                  size: 48,
                  radius: 10,
                  fallbackArtist: track.primaryArtist,
                  fallbackTitle: track.title,
                ),
                if (isCurrent)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.54),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: KodaMiniWaveBars(
                        playing: store.isPlaying,
                        color: p.lime,
                        height: 15,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.title(
                            isCurrent ? p.lime : p.text,
                            size: 15,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (track.explicit) ...[
                        const SizedBox(width: 6),
                        KodaExplicitBadge(uncensored: store.settings.uncensoredMode),
                      ],
                      if (provTag.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                          decoration: BoxDecoration(
                            color: p.surface2,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: p.border, width: 0.7),
                          ),
                          child: Text(provTag, style: KodaType.monoStyle(p.text3, size: 8.5, weight: FontWeight.w700)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    showReason && track.waveReason != null
                        ? '${track.artistsDisplay} · ${track.waveReason!.label}'
                        : track.artistsDisplay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            if (downloading)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime),
                ),
              )
            else if (saved)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: KodaVectorIcon(KodaIcon.downloaded, size: 15, color: p.text3),
              ),
            if (track.duration > 0)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  formatDurationSec(track.duration),
                  style: KodaType.monoStyle(p.text3, size: 11.5),
                ),
              ),
            KodaTapScale(
              scale: 0.84,
              onTap: () => store.toggleLike(track),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: KodaVectorIcon(
                  liked ? KodaIcon.heartFilled : KodaIcon.heart,
                  size: 18,
                  color: liked ? p.lime : p.text3,
                ),
              ),
            ),
            if (onMore != null)
              KodaTapScale(
                scale: 0.84,
                onTap: onMore,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
                  child: KodaVectorIcon(KodaIcon.moreVertical, size: 18, color: p.text3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
