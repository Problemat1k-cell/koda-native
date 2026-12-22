import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_fx_sheet.dart';
import '../widgets/koda_queue_sheet.dart';
import '../widgets/koda_track_sheets.dart';
import 'koda_lyrics_screen.dart';

/// KODA v5 Full-Screen Player:
/// - 3 Signature Layouts: `cover` (1:1 Editorial), `vinyl` (Spinning OLED Vinyl), `full` (Full-Bleed Art)
/// - 4 Backdrops: `ambient`, `blur`, `tint`, `none` (Pure OLED #000)
/// - Precision Hardware Scrubber (ruler ticks reveal on drag with haptics) + embedded `Далее:` pill
/// - Live Антиблюр toggle (`E · Оригинал / Стандарт`), 6-band FX sheet, Karaoke Lyrics & Focus Mode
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

class _KodaPlayerScreenState extends State<KodaPlayerScreen> with TickerProviderStateMixin {
  double _dragOffsetY = 0.0;
  bool _focusMode = false;
  int _slideDir = 1;
  double? _scrubFrac;
  int _lastScrubNotch = -1;
  bool _showRemaining = false;

  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;
  late final AnimationController _vinylCtrl;
  late final AnimationController _scrubExpandCtrl;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _vinylCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18));
    _scrubExpandCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    widget.store.addListener(_syncVinyl);
    _syncVinyl();
  }

  void _syncVinyl() {
    if (!mounted) return;
    if (widget.store.isPlaying && widget.store.settings.playerStyle == 'vinyl') {
      if (!_vinylCtrl.isAnimating) _vinylCtrl.repeat();
    } else {
      if (_vinylCtrl.isAnimating) _vinylCtrl.stop(canceled: false);
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_syncVinyl);
    _snapCtrl.dispose();
    _vinylCtrl.dispose();
    _scrubExpandCtrl.dispose();
    super.dispose();
  }

  void _onSheetDragStart(DragStartDetails d) => _snapCtrl.stop();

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

  void _cyclePlayerStyle() {
    final cur = widget.store.settings.playerStyle;
    final next = switch (cur) {
      'cover' => 'vinyl',
      'vinyl' => 'full',
      _ => 'cover',
    };
    widget.store.hapticSelection();
    widget.store.updateSettings(widget.store.settings.copyWith(playerStyle: next));
    final label = switch (next) {
      'vinyl' => 'Стиль: Пластинка',
      'full' => 'Стиль: На весь экран',
      _ => 'Стиль: Обложка',
    };
    widget.store.showToast(label);
    _syncVinyl();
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

  Widget _buildBackdrop(KodaTrack track, KodaSettings s) {
    final mode = s.playerBackdrop;
    final intensity = s.trackTintIntensity.clamp(0.1, 1.0);
    final tint = widget.store.dynamicTrackTint;

    if (s.playerStyle == 'full') {
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.64,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              child: SizedBox.expand(
                key: ValueKey<String>('full_${track.trackKey}'),
                child: track.cover.startsWith('http')
                    ? CachedNetworkImage(
                        imageUrl: track.cover,
                        httpHeaders: kKodaImageHeaders,
                        fit: BoxFit.cover,
                        memCacheWidth: 900,
                      )
                    : Container(color: const Color(0xFF141519)),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.42),
                  Colors.black.withValues(alpha: 0.08),
                  Colors.black.withValues(alpha: 0.80),
                  const Color(0xFF000000),
                ],
                stops: const [0.0, 0.25, 0.56, 0.70],
              ),
            ),
          ),
        ],
      );
    }

    if (mode == 'none') return const SizedBox.shrink();

    if (mode == 'tint') {
      return IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.35),
              radius: 1.05,
              colors: [
                tint.withValues(alpha: (0.28 * intensity).clamp(0.05, 0.36)),
                const Color(0xFF000000),
              ],
            ),
          ),
        ),
      );
    }

    final isBlur = mode == 'blur';
    if (!track.cover.startsWith('http')) return const SizedBox.shrink();

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            child: Opacity(
              key: ValueKey<String>('bg_${track.cover}_$mode'),
              opacity: isBlur
                  ? (0.36 * intensity).clamp(0.12, 0.42)
                  : (0.18 * intensity).clamp(0.06, 0.24),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: isBlur ? 44 : 92,
                  sigmaY: isBlur ? 44 : 92,
                ),
                child: CachedNetworkImage(
                  imageUrl: track.cover,
                  httpHeaders: kKodaImageHeaders,
                  fit: BoxFit.cover,
                  memCacheWidth: isBlur ? 220 : 120,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.28),
                  Colors.black.withValues(alpha: 0.62),
                  const Color(0xFF000000),
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArtworkStage(KodaTrack track, KodaSettings s, double maxArt) {
    if (s.playerStyle == 'full') {
      // Interactive swipe zone over the full-bleed artwork
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: () => _handleDoubleTapCover(track),
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -260) {
              _skipNext();
            } else if (v > 260) {
              _skipPrev();
            }
          },
          child: const SizedBox.expand(),
        ),
      );
    }

    if (s.playerStyle == 'vinyl') {
      final discSize = (maxArt * 0.96).clamp(240.0, 326.0);
      return GestureDetector(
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
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          child: RotationTransition(
            turns: _vinylCtrl,
            child: SizedBox(
              width: discSize,
              height: discSize,
              child: CustomPaint(
                painter: _OledVinylPainter(),
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipOval(
                        child: KodaCoverArt(
                          url: track.cover,
                          size: discSize * 0.48,
                          radius: discSize * 0.24,
                          fallbackArtist: track.primaryArtist,
                          fallbackTitle: track.title,
                        ),
                      ),
                      // Center vinyl spindle hole with crisp #C5FB06 lime ring
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: const Color(0xFF070709),
                          shape: BoxShape.circle,
                          border: Border.all(color: kKodaLime.withValues(alpha: 0.85), width: 1.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Default `cover`: Crisp 1:1 Editorial Obsidian Frame with directional swipe morph
    return GestureDetector(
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
          constraints: BoxConstraints(maxWidth: maxArt, maxHeight: maxArt),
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
                padding: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s.coverRadius + 1),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0.05),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: widget.store.isPlaying ? 0.65 : 0.40),
                      blurRadius: widget.store.isPlaying ? 36 : 20,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: KodaCoverArt(
                  url: track.cover,
                  size: maxArt,
                  radius: s.coverRadius,
                  fallbackArtist: track.primaryArtist,
                  fallbackTitle: track.title,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _provLabel(String prov) => switch (prov) {
        'vk' => 'VK',
        'youtube' => 'YT',
        'soundcloud' => 'SC',
        'deezer' => 'DZ',
        'itunes' => 'AM',
        'yandex' => 'YM',
        _ => '',
      };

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
        final artMax = (screenSize.width - 52).clamp(240.0, 344.0);
        final provBadge = _provLabel(track.provider);
        final isFullLayout = s.playerStyle == 'full';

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
                  color: const Color(0xFF000000),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildBackdrop(track, s),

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
                                // ==================== 1. TOP BAR ====================
                                Row(
                                  children: [
                                    KodaTapScale(
                                      scale: 0.86,
                                      onTap: () => Navigator.of(context).pop(),
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.35),
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.8),
                                        ),
                                        child: const Center(child: KodaVectorIcon(KodaIcon.chevronDown, size: 19, color: Colors.white)),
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
                                                  style: KodaType.monoStyle(kKodaLime, size: 10.5, weight: FontWeight.w700, spacing: 1.4),
                                                ),
                                              )
                                            : KodaTapScale(
                                                scale: 0.96,
                                                onTap: () => showKodaQueueSheet(
                                                  context,
                                                  widget.store,
                                                  onOpenArtist: widget.onOpenArtist,
                                                ),
                                                child: Container(
                                                  height: 36,
                                                  padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black.withValues(alpha: 0.38),
                                                    borderRadius: BorderRadius.circular(999),
                                                    border: Border.all(color: Colors.white.withValues(alpha: 0.11), width: 0.8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      KodaMiniWaveBars(
                                                        playing: widget.store.isPlaying,
                                                        color: kKodaLime,
                                                        height: 11,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Flexible(
                                                        child: Text(
                                                          widget.store.playContext,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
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
                                                          style: KodaType.monoStyle(Colors.white, size: 10, weight: FontWeight.w700),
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
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: kKodaLime.withValues(alpha: 0.16),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: kKodaLime.withValues(alpha: 0.50)),
                                          ),
                                          child: const Center(child: KodaVectorIcon(KodaIcon.focus, size: 17, color: kKodaLime)),
                                        ),
                                      )
                                    else ...[
                                      // Quick Layout Switcher (Обложка -> Пластинка -> На весь экран)
                                      KodaTapScale(
                                        scale: 0.86,
                                        onTap: _cyclePlayerStyle,
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.35),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.8),
                                          ),
                                          child: Center(
                                            child: KodaVectorIcon(
                                              s.playerStyle == 'vinyl' ? KodaIcon.vinyl : KodaIcon.focus,
                                              size: 16.5,
                                              color: s.playerStyle != 'cover' ? kKodaLime : Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      KodaTapScale(
                                        scale: 0.86,
                                        onTap: () => showKodaTrackActionsSheet(
                                          context,
                                          widget.store,
                                          track,
                                          onToggleFocus: () => setState(() => _focusMode = !_focusMode),
                                          onOpenArtist: widget.onOpenArtist,
                                        ),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.35),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.8),
                                          ),
                                          child: const Center(child: KodaVectorIcon(KodaIcon.moreVertical, size: 18, color: Colors.white)),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),

                                if (!isFullLayout) const Spacer(),
                                _buildArtworkStage(track, s, artMax),
                                if (!isFullLayout) const Spacer(),

                                // ==================== 2. TITLE + ARTIST + LIVE АНТИБЛЮР ====================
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
                                                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white70),
                                                                ),
                                                              ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 7),
                                                    ConstrainedBox(
                                                      constraints: BoxConstraints(maxWidth: screenSize.width * 0.45),
                                                      child: Text(
                                                        track.artistsDisplay,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.74)),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (!_focusMode) ...[
                                                const SizedBox(width: 8),
                                                KodaTapScale(
                                                  scale: 0.90,
                                                  onTap: widget.store.toggleUncensoredCurrentTrack,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                                    decoration: BoxDecoration(
                                                      color: widget.store.currentTrackUncensored
                                                          ? kKodaLime.withValues(alpha: 0.16)
                                                          : Colors.white.withValues(alpha: 0.08),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(
                                                        color: widget.store.currentTrackUncensored
                                                            ? kKodaLime.withValues(alpha: 0.50)
                                                            : Colors.white.withValues(alpha: 0.14),
                                                        width: 0.8,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      widget.store.currentTrackUncensored ? 'E · Оригинал' : 'Стандарт',
                                                      style: KodaType.monoStyle(
                                                        widget.store.currentTrackUncensored ? kKodaLime : Colors.white60,
                                                        size: 9.5,
                                                        weight: FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                if (provBadge.isNotEmpty) ...[
                                                  const SizedBox(width: 5),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2.5),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white.withValues(alpha: 0.08),
                                                      borderRadius: BorderRadius.circular(5),
                                                    ),
                                                    child: Text(provBadge, style: KodaType.monoStyle(Colors.white54, size: 9, weight: FontWeight.w700)),
                                                  ),
                                                ],
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // ==================== 3. PRECISION HARDWARE SCRUBBER + «ДАЛЕЕ:» ====================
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
                                            void updateDx(double dx) {
                                              if (w <= 0) return;
                                              final f = (dx / w).clamp(0.0, 1.0);
                                              final notch = (f * 24).floor();
                                              if (notch != _lastScrubNotch) {
                                                _lastScrubNotch = notch;
                                                widget.store.hapticSelection();
                                              }
                                              setState(() => _scrubFrac = f);
                                            }

                                            return GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onHorizontalDragStart: (d) {
                                                _scrubExpandCtrl.forward();
                                                updateDx(d.localPosition.dx);
                                              },
                                              onHorizontalDragUpdate: (d) => updateDx(d.localPosition.dx),
                                              onHorizontalDragEnd: (_) {
                                                final f = _scrubFrac;
                                                _scrubExpandCtrl.reverse();
                                                setState(() {
                                                  _scrubFrac = null;
                                                  _lastScrubNotch = -1;
                                                });
                                                if (f != null) widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                              },
                                              onTapDown: (d) {
                                                widget.store.hapticSelection();
                                                final f = (d.localPosition.dx / w).clamp(0.0, 1.0);
                                                widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                              },
                                              child: SizedBox(
                                                height: 30,
                                                width: w,
                                                child: AnimatedBuilder(
                                                  animation: _scrubExpandCtrl,
                                                  builder: (_, __) => CustomPaint(
                                                    painter: _KodaScrubberPainter(
                                                      progress: frac,
                                                      expand: Curves.easeOutCubic.transform(_scrubExpandCtrl.value),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              formatDurationSec(shownPos),
                                              style: KodaType.monoStyle(_scrubFrac != null ? kKodaLime : Colors.white60, size: 11.5),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: (!_focusMode && nextTrack != null)
                                                  ? Center(
                                                      child: KodaTapScale(
                                                        scale: 0.95,
                                                        onTap: () => showKodaQueueSheet(
                                                          context,
                                                          widget.store,
                                                          onOpenArtist: widget.onOpenArtist,
                                                        ),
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
                                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.72)),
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
                                                style: KodaType.monoStyle(Colors.white60, size: 11.5),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    );
                                  },
                                ),

                                const SizedBox(height: 18),

                                // ==================== 4. SIGNATURE KODA MATTE HARDWARE TRANSPORT ====================
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    if (!_focusMode)
                                      _transportBtn(
                                        icon: KodaIcon.shuffle,
                                        size: 20,
                                        color: widget.store.shuffle ? kKodaLime : Colors.white.withValues(alpha: 0.50),
                                        onTap: widget.store.toggleShuffle,
                                      )
                                    else
                                      _transportBtn(
                                        icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                                        size: 21,
                                        color: liked ? kKodaLime : Colors.white.withValues(alpha: 0.65),
                                        onTap: () => widget.store.toggleLike(track),
                                      ),
                                    _transportBtn(
                                      icon: KodaIcon.prev,
                                      size: 26,
                                      color: Colors.white,
                                      onTap: _skipPrev,
                                    ),
                                    // Matte dark obsidian glass orb with razor 1px bevel + #C5FB06 lime glyph
                                    KodaTapScale(
                                      scale: 0.89,
                                      onTap: widget.store.togglePlayPause,
                                      child: Container(
                                        width: 66,
                                        height: 66,
                                        padding: const EdgeInsets.all(1),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.white.withValues(alpha: 0.26),
                                              Colors.white.withValues(alpha: 0.06),
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.65),
                                              blurRadius: 20,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [Color(0xFF1D1F25), Color(0xFF101115)],
                                            ),
                                          ),
                                          child: Center(
                                            child: widget.store.loadingTrack
                                                ? const SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child: CircularProgressIndicator(strokeWidth: 2.2, color: kKodaLime),
                                                  )
                                                : KodaVectorIcon(
                                                    widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                                    size: 27,
                                                    color: kKodaLime,
                                                  ),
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
                                        icon: widget.store.repeatMode == KodaRepeatMode.one
                                            ? KodaIcon.repeatOne
                                            : KodaIcon.repeat,
                                        size: 20,
                                        color: widget.store.repeatMode != KodaRepeatMode.off
                                            ? kKodaLime
                                            : Colors.white.withValues(alpha: 0.50),
                                        onTap: widget.store.cycleRepeatMode,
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

                                // ==================== 5. CLEAN BOTTOM ACTION BAR ====================
                                if (!_focusMode) ...[
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Left: Collection actions (+ | Heart | Download)
                                      Row(
                                        children: [
                                          _dockIconBtn(
                                            icon: KodaIcon.plus,
                                            color: Colors.white.withValues(alpha: 0.80),
                                            onTap: () => showKodaAddToPlaylistSheet(context, widget.store, track),
                                          ),
                                          const SizedBox(width: 4),
                                          _dockIconBtn(
                                            icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                                            color: liked ? kKodaLime : Colors.white.withValues(alpha: 0.80),
                                            onTap: () => widget.store.toggleLike(track),
                                          ),
                                          const SizedBox(width: 4),
                                          if (downloading)
                                            const SizedBox(
                                              width: 40,
                                              height: 40,
                                              child: Center(
                                                child: SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child: CircularProgressIndicator(strokeWidth: 1.8, color: kKodaLime),
                                                ),
                                              ),
                                            )
                                          else
                                            _dockIconBtn(
                                              icon: saved ? KodaIcon.downloaded : KodaIcon.download,
                                              color: saved ? kKodaLime : Colors.white.withValues(alpha: 0.80),
                                              onTap: () => widget.store.toggleOfflineDownload(track),
                                            ),
                                        ],
                                      ),

                                      // Right: Experience actions (Lyrics | Queue | FX Console)
                                      Row(
                                        children: [
                                          _dockIconBtn(
                                            icon: KodaIcon.lyrics,
                                            color: Colors.white.withValues(alpha: 0.80),
                                            onTap: _openLyrics,
                                          ),
                                          const SizedBox(width: 4),
                                          _dockIconBtn(
                                            icon: KodaIcon.queue,
                                            color: Colors.white.withValues(alpha: 0.80),
                                            onTap: () => showKodaQueueSheet(
                                              context,
                                              widget.store,
                                              onOpenArtist: widget.onOpenArtist,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          KodaTapScale(
                                            scale: 0.90,
                                            onTap: () => showKodaFxSheet(context, widget.store),
                                            child: Container(
                                              height: 36,
                                              padding: const EdgeInsets.symmetric(horizontal: 12),
                                              decoration: BoxDecoration(
                                                color: fxModified
                                                    ? kKodaLime.withValues(alpha: 0.16)
                                                    : Colors.white.withValues(alpha: 0.08),
                                                borderRadius: BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: fxModified
                                                      ? kKodaLime.withValues(alpha: 0.55)
                                                      : Colors.white.withValues(alpha: 0.12),
                                                  width: 0.8,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  KodaVectorIcon(
                                                    KodaIcon.audioFx,
                                                    size: 15,
                                                    color: fxModified ? kKodaLime : Colors.white,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    'EQ / FX',
                                                    style: KodaType.monoStyle(
                                                      fxModified ? kKodaLime : Colors.white,
                                                      size: 10.5,
                                                      weight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ] else
                                  const SizedBox(height: 12),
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

  Widget _transportBtn({required KodaIcon icon, required double size, required Color color, required VoidCallback onTap}) {
    return KodaTapScale(
      scale: 0.84,
      onTap: onTap,
      child: SizedBox(width: 46, height: 46, child: Center(child: KodaVectorIcon(icon, size: size, color: color))),
    );
  }

  Widget _dockIconBtn({required KodaIcon icon, required Color color, required VoidCallback onTap}) {
    return KodaTapScale(
      scale: 0.84,
      onTap: onTap,
      child: SizedBox(width: 40, height: 40, child: Center(child: KodaVectorIcon(icon, size: 19.5, color: color))),
    );
  }
}

class _KodaScrubberPainter extends CustomPainter {
  final double progress;
  final double expand;

  const _KodaScrubberPainter({required this.progress, required this.expand});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final cy = size.height * 0.5;
    final thumbX = (progress * w).clamp(1.5, w - 1.5);

    // Calibrated ruler ticks reveal cleanly ONLY while dragging
    if (expand > 0.02) {
      const tickCount = 36;
      final step = w / tickCount;
      for (int i = 0; i <= tickCount; i++) {
        final x = i * step;
        final isMajor = i % 6 == 0;
        final passed = x <= thumbX;
        final h = (isMajor ? 10.0 : 5.0) * expand;
        canvas.drawLine(
          Offset(x, cy - h * 0.5),
          Offset(x, cy + h * 0.5),
          Paint()
            ..color = passed
                ? kKodaLime.withValues(alpha: (isMajor ? 0.55 : 0.28) * expand)
                : Colors.white.withValues(alpha: (isMajor ? 0.24 : 0.11) * expand)
            ..strokeWidth = 1.0
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final railH = 2.4 + expand * 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - railH * 0.5, w, railH), Radius.circular(railH)),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - railH * 0.5, thumbX, railH), Radius.circular(railH)),
      Paint()..color = kKodaLime,
    );

    final needleH = 10.0 + expand * 7.0;
    final needleW = 2.6 + expand * 0.8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(thumbX, cy), width: needleW, height: needleH),
        Radius.circular(needleW * 0.5),
      ),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _KodaScrubberPainter old) => old.progress != progress || old.expand != expand;
}

class _OledVinylPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * 0.5;

    // Outer dark matte vinyl disc
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF17181C), Color(0xFF0A0B0D), Color(0xFF14161A)],
          stops: [0.0, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    // Subtle specular sheen sweep across vinyl grooves
    canvas.drawCircle(
      center,
      r - 1,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.11),
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.18, 0.42, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    // Fine concentric vinyl micro-grooves
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (int i = 0; i < 14; i++) {
      final gr = r * (0.52 + i * 0.032);
      groovePaint.color = Colors.white.withValues(alpha: i % 3 == 0 ? 0.085 : 0.04);
      canvas.drawCircle(center, gr, groovePaint);
    }

    // Crisp outer rim
    canvas.drawCircle(
      center,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.white.withValues(alpha: 0.16),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
