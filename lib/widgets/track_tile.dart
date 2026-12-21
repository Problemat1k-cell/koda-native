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
    final cachePx = (size * 2.5).round().clamp(120, 800);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF23252C), Color(0xFF121215)],
          ),
          border: Border.all(color: KodaColors.border),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: url.startsWith('http')
            ? CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: cachePx,
                memCacheHeight: cachePx,
                fadeInDuration: const Duration(milliseconds: 140),
                errorWidget: (_, __, ___) => _placeholder(),
                placeholder: (_, __) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Center(
      child: Icon(
        CupertinoIcons.music_note,
        color: Colors.white.withValues(alpha: 0.22),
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

  const KodaTrackTile({
    super.key,
    required this.track,
    required this.appState,
    required this.onTap,
    this.rankNumber,
  });

  @override
  Widget build(BuildContext context) {
    final cur = appState.currentTrack;
    final isCurrent = cur != null && cur.trackKey == track.trackKey;
    final liked = appState.isLiked(track);
    final saved = appState.isOfflineSaved(track);
    final downloading = appState.isDownloading(track);

    return Material(
      color: isCurrent ? Colors.white.withValues(alpha: 0.065) : Colors.transparent,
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
                      color: rankNumber! <= 3 ? KodaColors.lime : KodaColors.text3,
                    ),
                  ),
                ),
              if (rankNumber != null) const SizedBox(width: 6),
              Stack(
                alignment: Alignment.center,
                children: [
                  TrackCoverArt(url: track.cover, size: 48, radius: 10),
                  if (isCurrent)
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: MiniAcousticBars(playing: appState.isPlaying, height: 15),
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
                        color: isCurrent ? KodaColors.lime : KodaColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artistsDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: KodaColors.text2),
                    ),
                  ],
                ),
              ),
              if (track.duration > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Text(
                    formatDurationSec(track.duration),
                    style: const TextStyle(fontSize: 12, color: KodaColors.text3),
                  ),
                ),
              if (liked || saved || downloading)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => appState.toggleOfflineDownload(track),
                  icon: downloading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
                        )
                      : KodaVectorIcon(
                          saved ? KodaIconType.downloaded : KodaIconType.download,
                          size: 18,
                          color: saved ? KodaColors.lime : KodaColors.text3,
                        ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => appState.toggleLike(track),
                icon: Icon(
                  liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  size: 20,
                  color: liked ? KodaColors.lime : KodaColors.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
