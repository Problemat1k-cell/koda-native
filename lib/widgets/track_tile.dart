import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import 'koda_icons.dart';
import 'pulse_ribbon.dart';

class TrackCoverArt extends StatelessWidget {
  final String url;
  final double size;
  final double radius;

  const TrackCoverArt({
    super.key,
    required this.url,
    this.size = 48,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cachePx = (size * 2.5).round().clamp(120, 800);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: p.isLight
                ? const [Color(0xFFE2E5EC), Color(0xFFD2D6E0)]
                : const [Color(0xFF23252C), Color(0xFF121215)],
          ),
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: url.startsWith('http')
            ? CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: cachePx,
                memCacheHeight: cachePx,
                fadeInDuration: const Duration(milliseconds: 140),
                errorWidget: (_, __, ___) => _placeholder(p),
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
        size: size * 0.42,
      ),
    );
  }
}

class KodaTrackTile extends StatelessWidget {
  final KodaTrack track;
  final KodaAppState appState;
  final VoidCallback onTap;
  final int? rankNumber;
  final bool compact;

  const KodaTrackTile({
    super.key,
    required this.track,
    required this.appState,
    required this.onTap,
    this.rankNumber,
    this.compact = false,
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
          padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: compact ? 6 : 8),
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
                  TrackCoverArt(url: track.cover, size: compact ? 44 : 48, radius: 10),
                  if (isCurrent)
                    Container(
                      width: compact ? 44 : 48,
                      height: compact ? 44 : 48,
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
                        fontSize: compact ? 14.5 : 15,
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
              if (!compact && track.duration > 0)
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
              if (!compact)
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
