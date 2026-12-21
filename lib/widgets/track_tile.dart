import 'dart:async';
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
  Timer? _slowFallbackTimer;

  static bool _isSlowCdn(String u) {
    final low = u.toLowerCase();
    return low.contains('dzcdn.net') || low.contains('deezer.com');
  }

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
      _slowFallbackTimer?.cancel();
      _resolvedUrl = null;
      _attempted = false;
      _syncInitial();
    }
  }

  @override
  void dispose() {
    _slowFallbackTimer?.cancel();
    super.dispose();
  }

  void _syncInitial() {
    final a = widget.fallbackArtist ?? '';
    final t = widget.fallbackTitle ?? '';
    final hasMeta = a.isNotEmpty || t.isNotEmpty;

    if (hasMeta) {
      final cached = KodaApiService.cachedResolvedCover(a, t);
      if (cached != null && cached.startsWith('http')) {
        if (!widget.url.startsWith('http') || _isSlowCdn(widget.url)) {
          _resolvedUrl = cached;
          return;
        }
      }
    }

    if (!widget.url.startsWith('http')) {
      if (hasMeta) _triggerFallbackLookup();
      return;
    }

    // If URL is on Deezer CDN (often throttled in RU), pre-fetch fast iTunes cover in parallel!
    if (_isSlowCdn(widget.url) && hasMeta) {
      _slowFallbackTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted && _resolvedUrl == null) _triggerFallbackLookup();
      });
    }
  }

  Future<void> _triggerFallbackLookup() async {
    if (_attempted) return;
    final a = widget.fallbackArtist ?? '';
    final t = widget.fallbackTitle ?? '';
    if (a.isEmpty && t.isEmpty) return;
    _attempted = true;
    final found = await _coverApi.resolveTrackCover(a, t);
    if (mounted && found != null && found.startsWith('http')) {
      setState(() => _resolvedUrl = found);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cachePx = (widget.size * 2.2).round().clamp(120, 720);
    final activeUrl = (_resolvedUrl != null && _resolvedUrl!.startsWith('http'))
        ? _resolvedUrl!
        : widget.url;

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
                fadeInDuration: const Duration(milliseconds: 120),
                errorWidget: (_, __, ___) {
                  if (!_attempted && _resolvedUrl == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerFallbackLookup());
                  }
                  return _placeholder(p);
                },
                placeholder: (_, __) => _placeholder(p),
              )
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                    radius: 10,
                    fallbackArtist: track.primaryArtist,
                    fallbackTitle: track.title,
                  ),
                  if (isCurrent)
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.56),
                        borderRadius: BorderRadius.circular(10),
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
              if (track.duration > 0)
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
