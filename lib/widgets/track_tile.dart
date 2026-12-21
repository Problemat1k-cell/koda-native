import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import 'koda_icons.dart';
import 'pulse_ribbon.dart';

const Map<String, String> kImageHeaders = {
  'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
  'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
};

/// Optimizes Yandex & iTunes CDN URLs to lightweight 200x200 thumbnails for small list rows (4x-6x faster on LTE!).
String optimizeCoverUrlForSize(String url, double logicalSize) {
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

/// Renders either an HTTP URL (via CachedNetworkImage + browser headers) OR a base64 `data:image/...` URI!
class KodaSmartImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final int? memCacheWidth;
  final Widget? placeholder;

  static final Map<String, Uint8List> _decodedCache = {};

  const KodaSmartImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
    this.placeholder,
  });

  static Uint8List? _decodeDataUri(String uri) {
    final cached = _decodedCache[uri];
    if (cached != null) return cached;
    final comma = uri.indexOf(',');
    if (comma == -1) return null;
    try {
      final bytes = base64Decode(uri.substring(comma + 1));
      if (_decodedCache.length > 24) _decodedCache.clear();
      _decodedCache[uri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image')) {
      final bytes = _decodeDataUri(source);
      if (bytes != null) {
        return Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: true,
          cacheWidth: memCacheWidth,
        );
      }
      return placeholder ?? const SizedBox.shrink();
    }
    if (source.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: source,
        httpHeaders: kImageHeaders,
        fit: fit,
        memCacheWidth: memCacheWidth,
        fadeInDuration: const Duration(milliseconds: 100),
        errorWidget: (_, __, ___) => placeholder ?? const SizedBox.shrink(),
        placeholder: (_, __) => placeholder ?? const SizedBox.shrink(),
      );
    }
    return placeholder ?? const SizedBox.shrink();
  }
}

class TrackCoverArt extends StatefulWidget {
  final String url;
  final double size;
  final double radius;
  final String? fallbackArtist;
  final String? fallbackTitle;

  const TrackCoverArt({
    super.key,
    required this.url,
    this.size = 48,
    this.radius = 10,
    this.fallbackArtist,
    this.fallbackTitle,
  });

  @override
  State<TrackCoverArt> createState() => _TrackCoverArtState();
}

class _TrackCoverArtState extends State<TrackCoverArt> {
  static final KodaApiService _coverApi = KodaApiService();
  String? _resolvedUrl;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    _syncInitial();
  }

  @override
  void didUpdateWidget(covariant TrackCoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.fallbackArtist != widget.fallbackArtist ||
        oldWidget.fallbackTitle != widget.fallbackTitle) {
      _resolvedUrl = null;
      _attempted = false;
      _syncInitial();
    }
  }

  void _syncInitial() {
    final a = widget.fallbackArtist ?? '';
    final t = widget.fallbackTitle ?? '';
    final hasMeta = a.isNotEmpty || t.isNotEmpty;

    // 1. If we already have a cached resolved cover for an empty URL, use it immediately at 0ms
    if (!widget.url.startsWith('http') && !widget.url.startsWith('data:image') && hasMeta) {
      final cached = KodaApiService.cachedResolvedCover(a, t);
      if (cached != null && cached.startsWith('http')) {
        _resolvedUrl = cached;
      } else {
        _triggerFallbackLookup();
      }
    }
  }

  Future<void> _triggerFallbackLookup() async {
    if (_attempted) return;
    final a = widget.fallbackArtist ?? '';
    final t = widget.fallbackTitle ?? '';
    if (a.isEmpty && t.isEmpty) return;
    _attempted = true;
    final found = await _coverApi.resolveTrackCover(a, t);
    if (mounted && (widget.fallbackArtist ?? '') == a && (widget.fallbackTitle ?? '') == t && found != null && found.startsWith('http')) {
      setState(() => _resolvedUrl = found);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cachePx = (widget.size * 2.0).round().clamp(110, 680);
    final rawActive = (_resolvedUrl != null && _resolvedUrl!.startsWith('http'))
        ? _resolvedUrl!
        : widget.url;
    final activeUrl = optimizeCoverUrlForSize(rawActive, widget.size);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: p.isLight
                ? const [Color(0xFFE3E6ED), Color(0xFFD5D9E3)]
                : const [Color(0xFF21232B), Color(0xFF131418)],
          ),
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
        child: activeUrl.startsWith('http')
            ? CachedNetworkImage(
                imageUrl: activeUrl,
                httpHeaders: kImageHeaders,
                fit: BoxFit.cover,
                memCacheWidth: cachePx,
                memCacheHeight: cachePx,
                fadeInDuration: const Duration(milliseconds: 90),
                errorWidget: (_, __, ___) {
                  if (!_attempted && _resolvedUrl == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerFallbackLookup());
                  }
                  return _placeholder(p);
                },
                placeholder: (_, __) => _placeholder(p),
              )
            : activeUrl.startsWith('data:image')
                ? KodaSmartImage(source: activeUrl, memCacheWidth: cachePx, placeholder: _placeholder(p))
                : _placeholder(p),
      ),
    );
  }

  Widget _placeholder(KodaPalette p) {
    return Center(
      child: Icon(
        CupertinoIcons.music_note,
        color: p.text3,
        size: widget.size * 0.40,
      ),
    );
  }
}

class KodaTrackTile extends StatelessWidget {
  final KodaTrack track;
  final KodaAppState appState;
  final VoidCallback onTap;
  final int? rankNumber;

  const KodaTrackTile({
    super.key,
    required this.track,
    required this.appState,
    required this.onTap,
    this.rankNumber,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cur = appState.currentTrack;
    final isCurrent = cur != null && cur.trackKey == track.trackKey;
    final liked = appState.isLiked(track);
    final saved = appState.isOfflineSaved(track);
    final downloading = appState.isDownloading(track);

    return Material(
      color: isCurrent ? p.lime.withValues(alpha: p.isLight ? 0.10 : 0.08) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        onLongPress: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(track.artistsDisplay)),
            ListTile(leading: const Icon(Icons.playlist_play), title: const Text('Воспроизвести следующим'), onTap: () { Navigator.pop(ctx); appState.addToQueue(track, next: true); }),
            ListTile(leading: const Icon(Icons.queue_music), title: const Text('В конец очереди'), onTap: () { Navigator.pop(ctx); appState.addToQueue(track); }),
            ListTile(leading: const Icon(Icons.download), title: Text(saved ? 'Удалить загрузку' : 'Скачать'), onTap: () { Navigator.pop(ctx); appState.toggleOfflineDownload(track); }),
          ])),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              if (rankNumber != null)
                SizedBox(
                  width: 24,
                  child: Text(
                    '$rankNumber',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: rankNumber! <= 3 ? p.lime : p.text3,
                    ),
                  ),
                ),
              if (rankNumber != null) const SizedBox(width: 6),
              Stack(
                alignment: Alignment.center,
                children: [
                  TrackCoverArt(
                    url: track.cover,
                    size: 48,
                    radius: 11,
                    fallbackArtist: track.primaryArtist,
                    fallbackTitle: track.title,
                  ),
                  if (isCurrent)
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: MiniAcousticBars(playing: appState.isPlaying, color: KodaColors.lime, height: 15),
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
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isCurrent ? p.lime : p.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artistsDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: p.text2),
                    ),
                  ],
                ),
              ),
              if (track.duration > 0 && MediaQuery.sizeOf(context).width >= 420)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Text(
                    formatDurationSec(track.duration),
                    style: TextStyle(fontSize: 12, color: p.text3),
                  ),
                ),
              if (liked || saved || downloading)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => appState.toggleOfflineDownload(track),
                  icon: downloading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: p.lime),
                        )
                      : KodaVectorIcon(
                          saved ? KodaIconType.downloaded : KodaIconType.download,
                          size: 18,
                          color: saved ? p.lime : p.text3,
                        ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => appState.toggleLike(track),
                icon: Icon(
                  liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  size: 20,
                  color: liked ? p.lime : p.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
