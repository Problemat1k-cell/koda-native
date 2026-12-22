import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_halftone_wave.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_fx_sheet.dart';
import '../widgets/koda_queue_sheet.dart';
import 'koda_lyrics_screen.dart';

class KodaPlayerScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaPlayerScreen({
    super.key,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<KodaPlayerScreen> createState() => _KodaPlayerScreenState();
}

class _KodaPlayerScreenState extends State<KodaPlayerScreen> with SingleTickerProviderStateMixin {
  double _dragOffsetY = 0.0;
  bool _focusMode = false;
  int _slideDir = 1;
  double? _scrubFrac;
  bool _showRemaining = false;
  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  }

  @override
  void dispose() {
    _snapCtrl.dispose();
    super.dispose();
  }

  void _onSheetDragStart(DragStartDetails d) {
    _snapCtrl.stop();
  }

  void _onSheetDragUpdate(DragUpdateDetails d) {
    setState(() => _dragOffsetY = (_dragOffsetY + d.delta.dy).clamp(0.0, 640.0));
  }

  void _onSheetDragEnd(DragEndDetails d) {
    if (_dragOffsetY > 110 || (d.primaryVelocity ?? 0) > 460) {
      Navigator.of(context).pop();
      return;
    }
    _snapAnim = Tween<double>(begin: _dragOffsetY, end: 0.0).animate(
      CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutCubic),
    )..addListener(() {
        if (mounted) setState(() => _dragOffsetY = _snapAnim?.value ?? 0.0);
      });
    _snapCtrl.forward(from: 0.0);
  }

  void _handleDoubleTapCover(KodaTrack track) {
    final action = widget.store.settings.doubleTapCover;
    if (action == 'like') {
      widget.store.toggleLike(track);
    } else if (action == 'focus') {
      widget.store.hapticLight();
      setState(() => _focusMode = !_focusMode);
    }
  }

  void _skipNext() {
    setState(() => _slideDir = 1);
    widget.store.nextTrack(userInitiated: true);
  }

  void _skipPrev() {
    setState(() => _slideDir = -1);
    widget.store.previousTrack();
  }

  void _openLyrics() {
    widget.store.hapticLight();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => KodaLyricsScreen(store: widget.store),
        transitionsBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dragRatio = (_dragOffsetY / (screenSize.height * 0.55)).clamp(0.0, 1.0);
    final cornerRadius = dragRatio * 34.0;
    final sheetScale = 1.0 - dragRatio * 0.04;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final track = widget.store.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final s = widget.store.settings;
        final liked = widget.store.isLiked(track);
        final saved = widget.store.isOfflineSaved(track);
        final downloading = widget.store.isDownloading(track);
        final fxModified = widget.store.fx.isModified;
        final nextTrack = widget.store.nextUpTrack;
        final artistPic = widget.store.cachedArtistPic(track.primaryArtist) ?? '';
        final artMax = (screenSize.width - 48).clamp(240.0, 356.0);

        return Material(
          color: Colors.transparent,
          child: Transform.translate(
            offset: Offset(0, _dragOffsetY),
            child: Transform.scale(
              scale: sheetScale,
              alignment: Alignment.topCenter,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(cornerRadius)),
                child: Container(
                  color: const Color(0xFF060608),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Subtle restrained ambient artwork bleed (12% opacity, zero gaudy swamp)
                      if (s.ambientGlow && track.cover.startsWith('http'))
                        IgnorePointer(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 480),
                            child: Opacity(
                              key: ValueKey<String>('glow_${track.cover}'),
                              opacity: 0.14,
                              child: ImageFiltered(
                                imageFilter: ImageFilter.blur(sigmaX: 85, sigmaY: 85),
                                child: CachedNetworkImage(
                                  imageUrl: track.cover,
                                  httpHeaders: kKodaImageHeaders,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 120,
                                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ),

                      IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.30),
                                Colors.black.withValues(alpha: 0.62),
                                const Color(0xFF060608),
                              ],
                              stops: const [0.0, 0.52, 1.0],
                            ),
                          ),
                        ),
                      ),

                      SafeArea(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: _onSheetDragStart,
                          onVerticalDragUpdate: _onSheetDragUpdate,
                          onVerticalDragEnd: _onSheetDragEnd,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
                            child: Column(
                              children: [
                                // ==================== 1. TOP BAR (Chevron | Context Capsule | •••) ====================
                                Row(
                                  children: [
                                    KodaTapScale(
                                      scale: 0.86,
                                      onTap: () => Navigator.of(context).pop(),
                                      child: const SizedBox(
                                        width: 38,
                                        height: 38,
                                        child: Center(
                                          child: KodaVectorIcon(KodaIcon.chevronDown, size: 22, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Center(
                                        child: _focusMode
                                            ? Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withValues(alpha: 0.08),
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Text(
                                                  'ФОКУС',
                                                  style: KodaType.tabular(Colors.white70, size: 10.5, weight: FontWeight.w700, spacing: 1.4),
                                                ),
                                              )
                                            : KodaTapScale(
                                                scale: 0.96,
                                                onTap: () => showKodaQueueSheet(context, widget.store),
                                                child: Container(
                                                  height: 38,
                                                  padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white.withValues(alpha: 0.08),
                                                    borderRadius: BorderRadius.circular(999),
                                                    border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      KodaMiniWaveBars(
                                                        playing: widget.store.isPlaying,
                                                        color: Colors.white.withValues(alpha: 0.72),
                                                        height: 11,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      KodaCoverArt(
                                                        url: track.cover,
                                                        size: 24,
                                                        radius: 6,
                                                        fallbackArtist: track.primaryArtist,
                                                        fallbackTitle: track.title,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Flexible(
                                                        child: Text(
                                                          widget.store.playContext,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight: FontWeight.w600,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 7),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: Colors.white.withValues(alpha: 0.14),
                                                          borderRadius: BorderRadius.circular(999),
                                                        ),
                                                        child: Text(
                                                          '${widget.store.queue.length}',
                                                          style: KodaType.tabular(Colors.white, size: 10.5, weight: FontWeight.w700),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (_focusMode)
                                      KodaTapScale(
                                        scale: 0.86,
                                        onTap: () {
                                          widget.store.hapticLight();
                                          setState(() => _focusMode = false);
                                        },
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.12),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: KodaVectorIcon(KodaIcon.focus, size: 18, color: Colors.white),
                                          ),
                                        ),
                                      )
                                    else
                                      KodaTapScale(
                                        scale: 0.86,
                                        onTap: () => showKodaTrackActionsSheet(
                                          context,
                                          widget.store,
                                          track,
                                          onToggleFocus: () => setState(() => _focusMode = !_focusMode),
                                          onOpenArtist: widget.onOpenArtist,
                                        ),
                                        child: const SizedBox(
                                          width: 38,
                                          height: 38,
                                          child: Center(
                                            child: KodaVectorIcon(KodaIcon.moreVertical, size: 21, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),

                                const Spacer(),

                                // ==================== 2. CLEAN 1:1 ARTWORK WITH SWIPE MORPH TRANSITION ====================
                                GestureDetector(
                                  onDoubleTap: () => _handleDoubleTapCover(track),
                                  onHorizontalDragEnd: (d) {
                                    final v = d.primaryVelocity ?? 0;
                                    if (v < -260) {
                                      _skipNext();
                                    } else if (v > 260) {
                                      _skipPrev();
                                    }
                                  },
                                  child: AnimatedScale(
                                    scale: widget.store.isPlaying ? 1.0 : 0.94,
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOutCubic,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(maxWidth: artMax, maxHeight: artMax),
                                      child: AspectRatio(
                                        aspectRatio: 1,
                                        child: AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 300),
                                          switchInCurve: Curves.easeOutCubic,
                                          switchOutCurve: Curves.easeInCubic,
                                          transitionBuilder: (child, anim) {
                                            final incoming = child.key == ValueKey<String>(track.trackKey);
                                            final beginOff = Offset((incoming ? 0.15 : -0.15) * _slideDir, 0);
                                            return FadeTransition(
                                              opacity: anim,
                                              child: SlideTransition(
                                                position: Tween<Offset>(begin: beginOff, end: Offset.zero).animate(anim),
                                                child: ScaleTransition(
                                                  scale: Tween<double>(begin: 0.95, end: 1.0).animate(anim),
                                                  child: child,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Container(
                                            key: ValueKey<String>(track.trackKey),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(s.coverRadius),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withValues(alpha: widget.store.isPlaying ? 0.60 : 0.36),
                                                  blurRadius: widget.store.isPlaying ? 34 : 18,
                                                  offset: const Offset(0, 14),
                                                ),
                                              ],
                                            ),
                                            child: KodaCoverArt(
                                              url: track.cover,
                                              size: artMax,
                                              radius: s.coverRadius,
                                              fallbackArtist: track.primaryArtist,
                                              fallbackTitle: track.title,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const Spacer(),

                                // ==================== 3. TITLE + MINI ARTIST AVATAR + АНТИБЛЮР BADGE ====================
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            track.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: KodaType.display,
                                              fontSize: 23,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.5,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: [
                                              GestureDetector(
                                                onTap: widget.onOpenArtist == null
                                                    ? null
                                                    : () => widget.onOpenArtist!(track.primaryArtist, artistPic),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    ClipOval(
                                                      child: Container(
                                                        width: 22,
                                                        height: 22,
                                                        color: Colors.white.withValues(alpha: 0.14),
                                                        child: artistPic.startsWith('http')
                                                            ? KodaSmartImage(source: artistPic, memCacheWidth: 80)
                                                            : Center(
                                                                child: Text(
                                                                  track.primaryArtist.isNotEmpty
                                                                      ? track.primaryArtist[0].toUpperCase()
                                                                      : 'K',
                                                                  style: const TextStyle(
                                                                    fontSize: 10,
                                                                    fontWeight: FontWeight.w700,
                                                                    color: Colors.white70,
                                                                  ),
                                                                ),
                                                              ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 7),
                                                    ConstrainedBox(
                                                      constraints: BoxConstraints(maxWidth: screenSize.width * 0.52),
                                                      child: Text(
                                                        track.artistsDisplay,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 14.5,
                                                          fontWeight: FontWeight.w500,
                                                          color: Colors.white.withValues(alpha: 0.72),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (!_focusMode) ...[
                                                const SizedBox(width: 8),
                                                // Live Ravage Антиблюр Pill (tap switches Original / Standard!)
                                                KodaTapScale(
                                                  scale: 0.90,
                                                  onTap: widget.store.toggleUncensoredCurrentTrack,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                                    decoration: BoxDecoration(
                                                      color: widget.store.currentTrackUncensored
                                                          ? const Color(0x26C8FF2E)
                                                          : Colors.white.withValues(alpha: 0.08),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(
                                                        color: widget.store.currentTrackUncensored
                                                            ? const Color(0x66C8FF2E)
                                                            : Colors.white.withValues(alpha: 0.12),
                                                        width: 0.8,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      widget.store.currentTrackUncensored ? 'E · Оригинал' : 'Стандарт',
                                                      style: KodaType.tabular(
                                                        widget.store.currentTrackUncensored
                                                            ? const Color(0xFFC8FF2E)
                                                            : Colors.white60,
                                                        size: 9.5,
                                                        weight: FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // ==================== 4. SCRUBBER + EMBEDDED «ДАЛЕЕ:» CAPSULE BETWEEN TIMESTAMPS ====================
                                ValueListenableBuilder<Duration>(
                                  valueListenable: widget.store.positionNotifier,
                                  builder: (_, pos, __) {
                                    final durSec = widget.store.durationNotifier.value.inSeconds > 0
                                        ? widget.store.durationNotifier.value.inSeconds
                                        : (track.duration > 0 ? track.duration : 1);
                                    final posSec = pos.inSeconds.clamp(0, durSec);
                                    final frac = _scrubFrac ?? (posSec / durSec).clamp(0.0, 1.0);
                                    final shownPos = (frac * durSec).round();
                                    final remSec = (durSec - shownPos).clamp(0, durSec);

                                    return Column(
                                      children: [
                                        LayoutBuilder(
                                          builder: (_, cons) {
                                            final w = cons.maxWidth;
                                            final active = _scrubFrac != null;
                                            return GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onHorizontalDragStart: (d) {
                                                widget.store.hapticSelection();
                                                setState(() => _scrubFrac = (d.localPosition.dx / w).clamp(0.0, 1.0));
                                              },
                                              onHorizontalDragUpdate: (d) =>
                                                  setState(() => _scrubFrac = (d.localPosition.dx / w).clamp(0.0, 1.0)),
                                              onHorizontalDragEnd: (_) {
                                                final f = _scrubFrac;
                                                setState(() => _scrubFrac = null);
                                                if (f != null) widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                              },
                                              onTapDown: (d) {
                                                widget.store.hapticSelection();
                                                final f = (d.localPosition.dx / w).clamp(0.0, 1.0);
                                                widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                              },
                                              child: SizedBox(
                                                height: 24,
                                                width: w,
                                                child: Center(
                                                  child: Stack(
                                                    clipBehavior: Clip.none,
                                                    alignment: Alignment.centerLeft,
                                                    children: [
                                                      Container(
                                                        height: active ? 5.0 : 3.2,
                                                        width: w,
                                                        decoration: BoxDecoration(
                                                          color: Colors.white.withValues(alpha: 0.16),
                                                          borderRadius: BorderRadius.circular(999),
                                                        ),
                                                      ),
                                                      Container(
                                                        height: active ? 5.0 : 3.2,
                                                        width: (w * frac).clamp(0.0, w),
                                                        decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius: BorderRadius.circular(999),
                                                        ),
                                                      ),
                                                      Positioned(
                                                        left: (w * frac - (active ? 6.5 : 4.5)).clamp(0.0, w - 10),
                                                        child: AnimatedContainer(
                                                          duration: const Duration(milliseconds: 120),
                                                          width: active ? 13 : 9,
                                                          height: active ? 13 : 9,
                                                          decoration: const BoxDecoration(
                                                            color: Colors.white,
                                                            shape: BoxShape.circle,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Text(
                                              formatDurationSec(shownPos),
                                              style: KodaType.tabular(Colors.white60, size: 11.5),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: (!_focusMode && nextTrack != null)
                                                  ? Center(
                                                      child: KodaTapScale(
                                                        scale: 0.95,
                                                        onTap: () => showKodaQueueSheet(context, widget.store),
                                                        child: Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                                                          decoration: BoxDecoration(
                                                            color: Colors.white.withValues(alpha: 0.08),
                                                            borderRadius: BorderRadius.circular(999),
                                                          ),
                                                          child: Text(
                                                            'Далее: ${nextTrack.title}',
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight: FontWeight.w500,
                                                              color: Colors.white.withValues(alpha: 0.68),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : const SizedBox.shrink(),
                                            ),
                                            const SizedBox(width: 10),
                                            GestureDetector(
                                              onTap: () => setState(() => _showRemaining = !_showRemaining),
                                              child: Text(
                                                _showRemaining ? '-${formatDurationSec(remSec)}' : formatDurationSec(durSec),
                                                style: KodaType.tabular(Colors.white60, size: 11.5),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    );
                                  },
                                ),

                                const SizedBox(height: 18),

                                // ==================== 5. MONOLITHIC CAPSULE TRANSPORT BAR (DOTIFY SIGNATURE!) ====================
                                Container(
                                  height: 68,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.09), width: 0.8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (!_focusMode)
                                        _transportBtn(
                                          icon: widget.store.repeatMode == KodaRepeatMode.one
                                              ? KodaIcon.repeatOne
                                              : KodaIcon.repeat,
                                          size: 20,
                                          color: widget.store.repeatMode != KodaRepeatMode.off
                                              ? const Color(0xFFC8FF2E)
                                              : Colors.white.withValues(alpha: 0.56),
                                          onTap: widget.store.cycleRepeatMode,
                                        )
                                      else
                                        _transportBtn(
                                          icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                                          size: 20,
                                          color: liked ? const Color(0xFFC8FF2E) : Colors.white.withValues(alpha: 0.65),
                                          onTap: () => widget.store.toggleLike(track),
                                        ),
                                      _transportBtn(
                                        icon: KodaIcon.prev,
                                        size: 26,
                                        color: Colors.white,
                                        onTap: _skipPrev,
                                      ),
                                      KodaTapScale(
                                        scale: 0.88,
                                        onTap: widget.store.togglePlayPause,
                                        child: Container(
                                          width: 56,
                                          height: 56,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.14),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: widget.store.loadingTrack
                                                ? const SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                                  )
                                                : KodaVectorIcon(
                                                    widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                                    size: 26,
                                                    color: Colors.white,
                                                  ),
                                          ),
                                        ),
                                      ),
                                      _transportBtn(
                                        icon: KodaIcon.next,
                                        size: 26,
                                        color: Colors.white,
                                        onTap: _skipNext,
                                      ),
                                      if (!_focusMode)
                                        _transportBtn(
                                          icon: KodaIcon.shuffle,
                                          size: 20,
                                          color: widget.store.shuffle
                                              ? const Color(0xFFC8FF2E)
                                              : Colors.white.withValues(alpha: 0.56),
                                          onTap: widget.store.toggleShuffle,
                                        )
                                      else
                                        _transportBtn(
                                          icon: KodaIcon.lyrics,
                                          size: 20,
                                          color: Colors.white.withValues(alpha: 0.65),
                                          onTap: _openLyrics,
                                        ),
                                    ],
                                  ),
                                ),

                                // ==================== 6. TWO BOTTOM MICRO-CAPSULES (Collection Left | Experience Right) ====================
                                if (!_focusMode) ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Left Capsule: + | Heart | Download
                                      Container(
                                        height: 44,
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.08),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _microCapBtn(
                                              icon: KodaIcon.plus,
                                              color: Colors.white.withValues(alpha: 0.85),
                                              onTap: () => showKodaAddToPlaylistSheet(context, widget.store, track),
                                            ),
                                            _microCapBtn(
                                              icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                                              color: liked ? const Color(0xFFC8FF2E) : Colors.white.withValues(alpha: 0.85),
                                              onTap: () => widget.store.toggleLike(track),
                                            ),
                                            if (downloading)
                                              const SizedBox(
                                                width: 40,
                                                height: 40,
                                                child: Center(
                                                  child: SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child: CircularProgressIndicator(strokeWidth: 1.8, color: Color(0xFFC8FF2E)),
                                                  ),
                                                ),
                                              )
                                            else
                                              _microCapBtn(
                                                icon: saved ? KodaIcon.downloaded : KodaIcon.download,
                                                color: saved ? const Color(0xFFC8FF2E) : Colors.white.withValues(alpha: 0.85),
                                                onTap: () => widget.store.toggleOfflineDownload(track),
                                              ),
                                          ],
                                        ),
                                      ),

                                      // Right Capsule: Lyrics | Audio FX Sheet
                                      Container(
                                        height: 44,
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.08),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _microCapBtn(
                                              icon: KodaIcon.lyrics,
                                              color: Colors.white.withValues(alpha: 0.85),
                                              onTap: _openLyrics,
                                            ),
                                            _microCapBtn(
                                              icon: KodaIcon.audioFx,
                                              color: fxModified ? const Color(0xFFC8FF2E) : Colors.white.withValues(alpha: 0.85),
                                              onTap: () => showKodaFxSheet(context, widget.store),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else
                                  const SizedBox(height: 14),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _transportBtn({
    required KodaIcon icon,
    required double size,
    required Color color,
    required VoidCallback onTap,
  }) {
    return KodaTapScale(
      scale: 0.84,
      onTap: onTap,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Center(child: KodaVectorIcon(icon, size: size, color: color)),
      ),
    );
  }

  Widget _microCapBtn({
    required KodaIcon icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return KodaTapScale(
      scale: 0.84,
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(child: KodaVectorIcon(icon, size: 19, color: color)),
      ),
    );
  }
}
