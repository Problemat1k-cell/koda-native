import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_marquee.dart';
import '../../../core/ui/koda_provider_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_fx_sheet.dart';
import '../widgets/koda_queue_sheet.dart';
import '../widgets/koda_track_sheets.dart';
import '../../social/screens/koda_dm_chat_screen.dart';
import '../../social/widgets/koda_jam_sheet.dart';
import 'koda_ambient_screen.dart';
import 'koda_lyrics_screen.dart';

/// KODA v5.1 Full-Screen Player:
/// - True interactive horizontal PageView cover carousel (next/prev covers slide directly with your finger!)
/// - 100% harmonized with active App Theme (AMOLED / Lavender / Sky / Mint / Sunset / Light / Track Tint)
/// - Real dominant cover color glow/tint + 3 layouts (`cover`, `vinyl`, `full`)
/// - Smooth Marquee title for long track names + Hero morph from Mini-Player + interactive drag-down dismiss
class KodaPlayerScreen extends StatefulWidget {
  static int _openCount = 0;
  static bool get isOpen => _openCount > 0;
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
  double? _scrubFrac;
  int _lastScrubNotch = -1;
  bool _showRemaining = false;
  int _coverTapCount = 0;
  Timer? _coverTapTimer;

  late PageController _pageCtrl;
  int _lastKnownQueueIndex = 0;
  int _lastKnownQueueLen = 0;
  bool _programmaticScroll = false;

  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;
  late final AnimationController _vinylCtrl;
  late final AnimationController _scrubExpandCtrl;
  late final AnimationController _jamPulseCtrl;
  KodaJamReaction? _visibleJamReaction;
  Timer? _jamReactionHideTimer;

  @override
  void initState() {
    super.initState();
    KodaPlayerScreen._openCount++;
    _lastKnownQueueIndex = widget.store.queueIndex;
    _lastKnownQueueLen = widget.store.queue.length;
    _pageCtrl = PageController(
      initialPage: _lastKnownQueueIndex.clamp(0, widget.store.queue.isEmpty ? 0 : widget.store.queue.length - 1),
      viewportFraction: widget.store.settings.playerStyle == 'full' ? 1.0 : 0.88,
    );
    _snapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _vinylCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18));
    _scrubExpandCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    _jamPulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    widget.store.addListener(_onStoreSync);
    widget.store.jamReactionNotifier.addListener(_onJamReaction);
    _syncVinyl();
  }

  void _onJamReaction() {
    final rx = widget.store.jamReactionNotifier.value;
    if (rx == null || !mounted) return;
    _jamReactionHideTimer?.cancel();
    setState(() => _visibleJamReaction = rx);
    _jamPulseCtrl.forward(from: 0.0);
    _jamReactionHideTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _visibleJamReaction = null);
    });
  }

  Color _parseHexColor(String hex, Color fallback) {
    final clean = hex.replaceFirst('#', '').trim();
    if (clean.length == 6) {
      final v = int.tryParse('FF$clean', radix: 16);
      if (v != null) return Color(v);
    }
    return fallback;
  }

  void _openShareMomentSheet(KodaTrack track, KodaMomentBookmark bm) {
    final p = KodaPalette.of(context);
    final friends = widget.store.friends;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).padding.bottom + 20),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)))),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text('Момент @${formatDurationSec(bm.positionSec)}', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.of(ctx).pop();
                    widget.store.removeMomentBookmark(track.trackKey, bm.positionSec);
                    widget.store.showToast('Момент удалён');
                  },
                  child: Text('Удалить', style: KodaType.caption(p.danger, size: 13, weight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (friends.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('Добавьте друга в Профиле, чтобы отправлять ему моменты в личку.', style: KodaType.caption(p.text2, size: 13)),
              ),
            ...friends.take(6).map((f) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ClipOval(
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: f.avatarUrl.isNotEmpty
                          ? KodaSmartImage(source: f.avatarUrl, memCacheWidth: 96)
                          : Container(color: p.surface2, child: Center(child: KodaVectorIcon(KodaIcon.profile, size: 18, color: p.text2))),
                    ),
                  ),
                  title: Text(f.displayName, style: KodaType.title(p.text, size: 14.5)),
                  trailing: KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => KodaDmChatScreen(
                          store: widget.store,
                          friendTgId: f.tgId,
                          friendName: f.displayName,
                          friendAvatar: f.avatarUrl,
                          initialAttachedTrack: track,
                          initialDraftText: 'Слушай этот момент @${formatDurationSec(bm.positionSec)}',
                        ),
                      ),
                    );
                  },
                )),
          ],
        ),
      ),
    );
  }

  void _rebuildPageControllerIfNeeded(String style) {
    final targetFrac = style == 'full' ? 1.0 : 0.88;
    if ((_pageCtrl.viewportFraction - targetFrac).abs() > 0.01) {
      final curPage = widget.store.queueIndex.clamp(0, widget.store.queue.isEmpty ? 0 : widget.store.queue.length - 1);
      final old = _pageCtrl;
      _pageCtrl = PageController(initialPage: curPage, viewportFraction: targetFrac);
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void _onStoreSync() {
    if (!mounted) return;
    _syncVinyl();
    final qLen = widget.store.queue.length;
    final qIdx = widget.store.queueIndex;

    if (qLen == 0) return;

    if (qLen != _lastKnownQueueLen && qIdx != _lastKnownQueueIndex) {
      _lastKnownQueueLen = qLen;
      _lastKnownQueueIndex = qIdx;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageCtrl.hasClients) return;
        final safeLen = widget.store.queue.length;
        if (safeLen == 0) return;
        _programmaticScroll = true;
        _pageCtrl.jumpToPage(widget.store.queueIndex.clamp(0, safeLen - 1));
        _programmaticScroll = false;
      });
      return;
    }

    _lastKnownQueueLen = qLen;
    if (qIdx != _lastKnownQueueIndex) {
      _lastKnownQueueIndex = qIdx;
      if (_pageCtrl.hasClients) {
        final curPage = (_pageCtrl.page ?? qIdx.toDouble()).round();
        if (curPage != qIdx) {
          _programmaticScroll = true;
          _pageCtrl
              .animateToPage(
                qIdx.clamp(0, qLen - 1),
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
              )
              .whenComplete(() => _programmaticScroll = false);
        }
      }
    }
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
    if (KodaPlayerScreen._openCount > 0) KodaPlayerScreen._openCount--;
    _coverTapTimer?.cancel();
    _jamReactionHideTimer?.cancel();
    widget.store.removeListener(_onStoreSync);
    widget.store.jamReactionNotifier.removeListener(_onJamReaction);
    _pageCtrl.dispose();
    _snapCtrl.dispose();
    _vinylCtrl.dispose();
    _scrubExpandCtrl.dispose();
    _jamPulseCtrl.dispose();
    super.dispose();
  }

  void _onSheetDragStart(DragStartDetails d) => _snapCtrl.stop();

  void _onSheetDragUpdate(DragUpdateDetails d) {
    setState(() => _dragOffsetY = (_dragOffsetY + d.delta.dy).clamp(0.0, 640.0));
  }

  void _onSheetDragEnd(DragEndDetails d) {
    if (_dragOffsetY > 105 || (d.primaryVelocity ?? 0) > 420) {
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

  void _executeCoverGesture(String action, KodaTrack track) {
    switch (action) {
      case 'like':
        widget.store.toggleLike(track);
        break;
      case 'focus':
        widget.store.hapticLight();
        setState(() => _focusMode = !_focusMode);
        break;
      case 'lyrics':
        _openLyrics();
        break;
      case 'next':
        widget.store.nextTrack(userInitiated: true);
        break;
      default:
        break;
    }
  }

  void _onCoverTap(KodaTrack track) {
    _coverTapCount++;
    _coverTapTimer?.cancel();
    if (_coverTapCount >= 3) {
      _coverTapCount = 0;
      _executeCoverGesture(widget.store.settings.tripleTapCover, track);
      return;
    }
    _coverTapTimer = Timer(const Duration(milliseconds: 240), () {
      final count = _coverTapCount;
      _coverTapCount = 0;
      if (!mounted) return;
      if (count == 2) {
        _executeCoverGesture(widget.store.settings.doubleTapCover, track);
      }
    });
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

  Widget _buildBackdrop(KodaPalette p, KodaTrack track, KodaSettings s) {
    if (s.customPlayerBg.isNotEmpty && s.playerStyle != 'full') {
      Widget img = KodaSmartImage(source: s.customPlayerBg, fit: BoxFit.cover, memCacheWidth: 960);
      if (s.customBgBlur > 0.5) {
        img = ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: s.customBgBlur, sigmaY: s.customBgBlur),
          child: img,
        );
      }
      return IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            img,
            Container(color: Colors.black.withValues(alpha: s.customBgDim.clamp(0.12, 0.88))),
          ],
        ),
      );
    }

    final mode = s.playerBackdrop;
    final intensity = s.trackTintIntensity.clamp(0.1, 1.0);
    final tint = widget.store.dynamicTrackTint;

    if (s.playerStyle == 'full') {
      // Full-bleed swipeable art sits directly in the background PageView!
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.66,
            child: PageView.builder(
              controller: _pageCtrl,
              physics: const BouncingScrollPhysics(),
              itemCount: widget.store.queue.length,
              onPageChanged: (idx) {
                if (!_programmaticScroll && idx != widget.store.queueIndex) {
                  _lastKnownQueueIndex = idx;
                  widget.store.playQueueAt(idx);
                }
              },
              itemBuilder: (_, idx) {
                final t = widget.store.queue[idx];
                final img = t.cover.startsWith('http')
                    ? CachedNetworkImage(
                        imageUrl: kodaResolveImageUrl(t.cover),
                        httpHeaders: kKodaImageHeaders,
                        fit: BoxFit.cover,
                        memCacheWidth: 900,
                      )
                    : Container(color: p.surface2);
                return idx == widget.store.queueIndex
                    ? Hero(tag: 'koda_active_cover', child: img)
                    : img;
              },
            ),
          ),
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.44),
                    Colors.black.withValues(alpha: 0.06),
                    Colors.black.withValues(alpha: 0.84),
                    p.isLight ? const Color(0xFF0A0A0D) : p.bg,
                  ],
                  stops: const [0.0, 0.26, 0.56, 0.72],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (mode == 'none') return const SizedBox.shrink();

    if (mode == 'tint') {
      return IgnorePointer(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 520),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.35),
              radius: 1.15,
              colors: [
                tint.withValues(alpha: (p.isLight ? 0.20 : 0.32) * intensity),
                p.bg,
              ],
            ),
          ),
        ),
      );
    }

    final isBlur = mode == 'blur';
    if (!track.cover.startsWith('http')) {
      return IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.35),
              radius: 1.0,
              colors: [tint.withValues(alpha: 0.18 * intensity), p.bg],
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            child: Opacity(
              key: ValueKey<String>('bg_${track.cover}_$mode'),
              opacity: isBlur
                  ? (p.isLight ? 0.22 : 0.36) * intensity
                  : (p.isLight ? 0.14 : 0.22) * intensity,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: isBlur ? 24 : 32,
                  sigmaY: isBlur ? 24 : 32,
                ),
                child: CachedNetworkImage(
                  imageUrl: kodaResolveImageUrl(track.cover),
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
                  p.bg.withValues(alpha: p.isLight ? 0.45 : 0.24),
                  p.bg.withValues(alpha: p.isLight ? 0.78 : 0.62),
                  p.bg,
                ],
                stops: const [0.0, 0.56, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Interactive Horizontal Cover Carousel (Yandex Music / Dotify finger-tracking swipe!)
  Widget _buildCarouselStage(KodaPalette p, KodaSettings s, double stageSize) {
    final queue = widget.store.queue;
    if (s.playerStyle == 'full') {
      // Invisible tap target over the full-bleed artwork (swipes pass directly to background PageView!)
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            final cur = widget.store.currentTrack;
            if (cur != null) _onCoverTap(cur);
          },
          child: const SizedBox.expand(),
        ),
      );
    }

    final isVinyl = s.playerStyle == 'vinyl';
    final cardMax = (stageSize).clamp(240.0, 344.0);

    return SizedBox(
      height: cardMax + 14,
      width: double.infinity,
      child: PageView.builder(
        controller: _pageCtrl,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: queue.length,
        onPageChanged: (idx) {
          if (!_programmaticScroll && idx != widget.store.queueIndex) {
            _lastKnownQueueIndex = idx;
            widget.store.playQueueAt(idx);
          }
        },
        itemBuilder: (context, idx) {
          final itemTrack = queue[idx];
          final isCurrent = idx == widget.store.queueIndex;

          return AnimatedBuilder(
            animation: _pageCtrl,
            builder: (context, child) {
              double pageVal = widget.store.queueIndex.toDouble();
              if (_pageCtrl.hasClients && _pageCtrl.position.haveDimensions) {
                pageVal = _pageCtrl.page ?? pageVal;
              }
              final dist = (idx - pageVal).abs().clamp(0.0, 1.0);
              final scale = (1.0 - dist * 0.08) * (isCurrent && !widget.store.isPlaying ? 0.95 : 1.0);
              final opacity = (1.0 - dist * 0.32).clamp(0.55, 1.0);

              return Center(
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: scale,
                    child: child,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: GestureDetector(
                onTap: () => _onCoverTap(itemTrack),
                child: isVinyl
                    ? _buildVinylDisc(p, itemTrack, cardMax * 0.96, isCurrent)
                    : _buildCoverCard(p, s, itemTrack, cardMax, isCurrent),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCoverCard(KodaPalette p, KodaSettings s, KodaTrack itemTrack, double size, bool isCurrent) {
    final art = KodaCoverArt(
      url: itemTrack.cover,
      size: size,
      radius: s.coverRadius,
      fallbackArtist: itemTrack.primaryArtist,
      fallbackTitle: itemTrack.title,
    );

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(s.coverRadius + 1),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              p.borderHi,
              p.border,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isLight ? 0.16 : (isCurrent && widget.store.isPlaying ? 0.56 : 0.34)),
              blurRadius: isCurrent && widget.store.isPlaying ? 30 : 16,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: isCurrent ? Hero(tag: 'koda_active_cover', child: art) : art,
      ),
    );
  }

  Widget _buildVinylDisc(KodaPalette p, KodaTrack itemTrack, double discSize, bool isCurrent) {
    final innerCover = ClipOval(
      child: KodaCoverArt(
        url: itemTrack.cover,
        size: discSize * 0.48,
        radius: discSize * 0.24,
        fallbackArtist: itemTrack.primaryArtist,
        fallbackTitle: itemTrack.title,
      ),
    );
    final disc = SizedBox(
      width: discSize,
      height: discSize,
      child: CustomPaint(
        painter: _OledVinylPainter(accent: p.lime),
        child: Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              isCurrent ? Hero(tag: 'koda_active_cover', child: innerCover) : innerCover,
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF070709),
                  shape: BoxShape.circle,
                  border: Border.all(color: p.lime.withValues(alpha: 0.90), width: 1.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return isCurrent ? RotationTransition(turns: _vinylCtrl, child: disc) : disc;
  }

  bool _hasProvIcon(String prov) =>
      const {'vk', 'youtube', 'soundcloud', 'deezer', 'itunes', 'yandex'}.contains(prov.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dragRatio = (_dragOffsetY / (screenSize.height * 0.52)).clamp(0.0, 1.0);
    final cornerRadius = dragRatio * 36.0;
    final sheetScale = 1.0 - dragRatio * 0.055;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final track = widget.store.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final basePal = KodaPalette.of(context);
        final s = widget.store.settings;
        _rebuildPageControllerIfNeeded(s.playerStyle);

        final isFullLayout = s.playerStyle == 'full';
        final usePhotoOverlayColors = isFullLayout || s.customPlayerBg.isNotEmpty;
        // On Full-Bleed layout over photo, keep white foreground over dark gradient;
        // on Cover & Vinyl layouts, respect the user's chosen Theme Palette 100%!
        final Color fg = usePhotoOverlayColors ? Colors.white : basePal.text;
        final Color fg2 = usePhotoOverlayColors ? Colors.white.withValues(alpha: 0.72) : basePal.text2;
        final Color fg3 = usePhotoOverlayColors ? Colors.white.withValues(alpha: 0.48) : basePal.text3;
        final Color accent = basePal.lime;
        final Color pillBg = usePhotoOverlayColors
            ? Colors.black.withValues(alpha: 0.38)
            : basePal.surface.withValues(alpha: basePal.isLight ? 0.88 : 0.78);
        final Color pillBorder = usePhotoOverlayColors ? Colors.white.withValues(alpha: 0.14) : basePal.borderHi;
        final Color bgCol = usePhotoOverlayColors ? const Color(0xFF0A0A0D) : basePal.bg;

        final liked = widget.store.isLiked(track);
        final saved = widget.store.isOfflineSaved(track);
        final downloading = widget.store.isDownloading(track);
        final fxModified = widget.store.fx.isModified;
        final nextTrack = widget.store.nextUpTrack;
        final artistPic = widget.store.cachedArtistPic(track.primaryArtist) ?? '';
        if (artistPic.isEmpty && track.primaryArtist.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) => widget.store.ensureArtistPic(track.primaryArtist));
        }
        final artMax = (screenSize.width * 0.80).clamp(240.0, 336.0);

        return Material(
          color: Colors.black.withValues(alpha: (1.0 - dragRatio) * 0.55),
          child: Transform.translate(
            offset: Offset(0, _dragOffsetY),
            child: Transform.scale(
              scale: sheetScale,
              alignment: Alignment.topCenter,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(cornerRadius)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  color: bgCol,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildBackdrop(basePal, track, s),

                      SafeArea(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: _onSheetDragStart,
                          onVerticalDragUpdate: _onSheetDragUpdate,
                          onVerticalDragEnd: _onSheetDragEnd,
                          child: Column(
                            children: [
                              // ==================== 1. TOP BAR ====================
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                                child: Row(
                                  children: [
                                    KodaTapScale(
                                      scale: 0.86,
                                      onTap: () => Navigator.of(context).pop(),
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: pillBg,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: pillBorder, width: 0.8),
                                        ),
                                        child: Center(child: KodaVectorIcon(KodaIcon.chevronDown, size: 19, color: fg)),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Center(
                                        child: _focusMode
                                            ? Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: pillBg,
                                                  borderRadius: BorderRadius.circular(999),
                                                  border: Border.all(color: pillBorder, width: 0.8),
                                                ),
                                                child: Text(
                                                  'ФОКУС',
                                                  style: KodaType.monoStyle(accent, size: 10.5, weight: FontWeight.w700, spacing: 1.4),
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
                                                    color: pillBg,
                                                    borderRadius: BorderRadius.circular(999),
                                                    border: Border.all(color: pillBorder, width: 0.8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      if (s.showMiniCoverInPlayer)
                                                        KodaCoverArt(
                                                          url: track.cover,
                                                          size: 20,
                                                          radius: 10,
                                                          fallbackArtist: track.primaryArtist,
                                                          fallbackTitle: track.title,
                                                        )
                                                      else
                                                        KodaMiniWaveBars(
                                                          playing: widget.store.isPlaying,
                                                          color: accent,
                                                          height: 11,
                                                        ),
                                                      const SizedBox(width: 8),
                                                      Flexible(
                                                        child: ConstrainedBox(
                                                          constraints: BoxConstraints(maxWidth: screenSize.width * 0.42),
                                                          child: KodaMarqueeText(
                                                            text: widget.store.playContext,
                                                            gap: 28,
                                                            velocity: 26,
                                                            style: KodaType.caption(fg, size: 12.5, weight: FontWeight.w600),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 7),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: fg.withValues(alpha: 0.12),
                                                          borderRadius: BorderRadius.circular(999),
                                                        ),
                                                        child: Text(
                                                          '${widget.store.queue.length}',
                                                          style: KodaType.monoStyle(fg, size: 10, weight: FontWeight.w700),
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
                                            color: accent.withValues(alpha: 0.16),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: accent.withValues(alpha: 0.50)),
                                          ),
                                          child: Center(child: KodaVectorIcon(KodaIcon.focus, size: 17, color: accent)),
                                        ),
                                      )
                                    else ...[
                                      if (widget.store.inJam) ...[
                                        KodaTapScale(
                                          scale: 0.86,
                                          onTap: () => widget.store.sendJamReaction(),
                                          onLongPress: () => showModalBottomSheet<void>(
                                            context: context,
                                            isScrollControlled: true,
                                            backgroundColor: Colors.transparent,
                                            builder: (_) => KodaJamSheet(store: widget.store),
                                          ),
                                          child: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.20),
                                              shape: BoxShape.circle,
                                              border: Border.all(color: accent.withValues(alpha: 0.55), width: 0.9),
                                            ),
                                            child: Center(child: KodaVectorIcon(KodaIcon.bolt, size: 16.5, color: accent)),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ] else ...[
                                        KodaTapScale(
                                          scale: 0.86,
                                          onTap: () {
                                            widget.store.hapticLight();
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(builder: (_) => KodaAmbientScreen(store: widget.store)),
                                            );
                                          },
                                          child: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: pillBg,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: pillBorder, width: 0.8),
                                            ),
                                            child: Center(child: KodaVectorIcon(KodaIcon.moon, size: 16, color: fg)),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      KodaTapScale(
                                        scale: 0.86,
                                        onTap: _cyclePlayerStyle,
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: pillBg,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: pillBorder, width: 0.8),
                                          ),
                                          child: Center(
                                            child: KodaVectorIcon(
                                              s.playerStyle == 'vinyl' ? KodaIcon.vinyl : KodaIcon.focus,
                                              size: 16.5,
                                              color: s.playerStyle != 'cover' ? accent : fg,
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
                                            color: pillBg,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: pillBorder, width: 0.8),
                                          ),
                                          child: Center(child: KodaVectorIcon(KodaIcon.moreVertical, size: 18, color: fg)),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              if (!isFullLayout) const Spacer(),

                              // ==================== 2. INTERACTIVE SWIPE CAROUSEL STAGE ====================
                              _buildCarouselStage(basePal, s, artMax),

                              if (!isFullLayout) const Spacer(),

                              // ==================== 3. BOTTOM METADATA, SCRUBBER, TRANSPORT & DOCK ====================
                              Padding(
                                padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                                child: Column(
                                  crossAxisAlignment: s.playerTitleAlign == 'center'
                                      ? CrossAxisAlignment.center
                                      : CrossAxisAlignment.start,
                                  children: [
                                    // Seamless Endless Marquee Track Title with Soft Edge Fade
                                    KodaMarqueeText(
                                      text: track.title,
                                      gap: 48,
                                      velocity: 36,
                                      style: TextStyle(
                                        fontFamily: KodaType.activeFontFamily,
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                        color: fg,
                                      ),
                                    ),
                                    const SizedBox(height: 5),

                                    // Artist + Mini Avatar + Live Антиблюр + Colored Platform Icon
                                    Row(
                                      mainAxisAlignment: s.playerTitleAlign == 'center'
                                          ? MainAxisAlignment.center
                                          : MainAxisAlignment.start,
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
                                                  color: fg.withValues(alpha: 0.12),
                                                  child: artistPic.startsWith('http')
                                                      ? KodaSmartImage(source: artistPic, memCacheWidth: 80)
                                                      : Center(
                                                          child: Text(
                                                            track.primaryArtist.isNotEmpty
                                                                ? track.primaryArtist[0].toUpperCase()
                                                                : 'K',
                                                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg2),
                                                          ),
                                                        ),
                                                ),
                                              ),
                                              const SizedBox(width: 7),
                                              ConstrainedBox(
                                                constraints: BoxConstraints(maxWidth: screenSize.width * 0.44),
                                                child: KodaMarqueeText(
                                                  text: track.artistsDisplay,
                                                  gap: 32,
                                                  velocity: 28,
                                                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: fg2),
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
                                                    ? accent.withValues(alpha: 0.16)
                                                    : fg.withValues(alpha: 0.08),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: widget.store.currentTrackUncensored
                                                      ? accent.withValues(alpha: 0.50)
                                                      : fg.withValues(alpha: 0.14),
                                                  width: 0.8,
                                                ),
                                              ),
                                              child: Text(
                                                widget.store.currentTrackUncensored ? 'E · Оригинал' : 'Стандарт',
                                                style: KodaType.monoStyle(
                                                  widget.store.currentTrackUncensored ? accent : fg2,
                                                  size: 9.5,
                                                  weight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (s.showProviderBadges && _hasProvIcon(track.provider)) ...[
                                            const SizedBox(width: 7),
                                            KodaProviderIcon(track.provider, size: 15),
                                          ],
                                        ],
                                      ],
                                    ),

                                    const SizedBox(height: 16),

                                    // Precision Hardware Scrubber + «Далее:»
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
                                                    height: s.customScrubberBg.isNotEmpty ? 36 : 30,
                                                    width: w,
                                                    child: Stack(
                                                      fit: StackFit.expand,
                                                      children: [
                                                        if (s.customScrubberBg.isNotEmpty)
                                                          ClipRRect(
                                                            borderRadius: BorderRadius.circular(12),
                                                            child: Stack(
                                                              fit: StackFit.expand,
                                                              children: [
                                                                Opacity(
                                                                  opacity: 0.42,
                                                                  child: KodaSmartImage(
                                                                    source: s.customScrubberBg,
                                                                    fit: BoxFit.cover,
                                                                    memCacheWidth: 420,
                                                                  ),
                                                                ),
                                                                Container(
                                                                  decoration: BoxDecoration(
                                                                    color: Colors.black.withValues(alpha: 0.30),
                                                                    borderRadius: BorderRadius.circular(12),
                                                                    border: Border.all(color: fg.withValues(alpha: 0.14), width: 0.7),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        Padding(
                                                          padding: EdgeInsets.symmetric(horizontal: s.customScrubberBg.isNotEmpty ? 10 : 0),
                                                          child: AnimatedBuilder(
                                                            animation: _scrubExpandCtrl,
                                                            builder: (_, __) => CustomPaint(
                                                              painter: _KodaScrubberPainter(
                                                                progress: frac,
                                                                expand: Curves.easeOutCubic.transform(_scrubExpandCtrl.value),
                                                                style: s.playerScrubberStyle,
                                                                accent: accent,
                                                                railColor: fg.withValues(alpha: 0.18),
                                                                needleColor: fg,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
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
                                                  style: KodaType.monoStyle(_scrubFrac != null ? accent : fg2, size: 11.5),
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
                                                              padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
                                                              decoration: BoxDecoration(
                                                                color: fg.withValues(alpha: 0.08),
                                                                borderRadius: BorderRadius.circular(999),
                                                              ),
                                                              child: Row(
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  KodaCoverArt(
                                                                    url: nextTrack.cover,
                                                                    size: 18,
                                                                    radius: 9,
                                                                    fallbackArtist: nextTrack.primaryArtist,
                                                                    fallbackTitle: nextTrack.title,
                                                                  ),
                                                                  const SizedBox(width: 6),
                                                                  Flexible(
                                                                    child: KodaMarqueeText(
                                                                      text: 'Далее: ${nextTrack.title}',
                                                                      gap: 28,
                                                                      velocity: 28,
                                                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: fg2),
                                                                    ),
                                                                  ),
                                                                ],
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
                                                    style: KodaType.monoStyle(fg2, size: 11.5),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (!_focusMode && widget.store.momentsForTrack(track.trackKey).isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              SizedBox(
                                                height: 26,
                                                child: ListView.separated(
                                                  scrollDirection: Axis.horizontal,
                                                  itemCount: widget.store.momentsForTrack(track.trackKey).length,
                                                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                                                  itemBuilder: (_, mIdx) {
                                                    final bm = widget.store.momentsForTrack(track.trackKey)[mIdx];
                                                    return GestureDetector(
                                                      onTap: () => widget.store.seekTo(Duration(seconds: bm.positionSec)),
                                                      onLongPress: () => _openShareMomentSheet(track, bm),
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 9),
                                                        alignment: Alignment.center,
                                                        decoration: BoxDecoration(
                                                          color: accent.withValues(alpha: 0.16),
                                                          borderRadius: BorderRadius.circular(999),
                                                          border: Border.all(color: accent.withValues(alpha: 0.42), width: 0.7),
                                                        ),
                                                        child: Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            KodaVectorIcon(KodaIcon.bookmark, size: 10.5, color: accent, filled: true),
                                                            const SizedBox(width: 4),
                                                            Text(
                                                              formatDurationSec(bm.positionSec),
                                                              style: KodaType.monoStyle(accent, size: 10, weight: FontWeight.w700),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ],
                                          ],
                                        );
                                      },
                                    ),

                                    const SizedBox(height: 18),

                                    // Stylized KODA v6.3 Frosted-Glass Transport Capsule
                                    Container(
                                      height: 76,
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: usePhotoOverlayColors
                                            ? Colors.white.withValues(alpha: 0.11)
                                            : (basePal.isLight ? Colors.black.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.08)),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: pillBorder, width: 0.9),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: basePal.isLight && !usePhotoOverlayColors ? 0.08 : 0.36),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          if (!_focusMode)
                                            _transportBtn(
                                              icon: widget.store.repeatMode == KodaRepeatMode.one
                                                  ? KodaIcon.repeatOne
                                                  : KodaIcon.repeat,
                                              size: 19.5,
                                              color: widget.store.repeatMode != KodaRepeatMode.off ? accent : fg3,
                                              onTap: widget.store.cycleRepeatMode,
                                            )
                                          else
                                            _transportBtn(
                                              icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                                              size: 21,
                                              color: liked ? accent : fg2,
                                              onTap: () => widget.store.toggleLike(track),
                                            ),
                                          _transportBtn(
                                            icon: KodaIcon.prev,
                                            size: 26,
                                            color: fg,
                                            onTap: widget.store.previousTrack,
                                          ),
                                          KodaTapScale(
                                            scale: 0.89,
                                            onTap: widget.store.togglePlayPause,
                                            child: Container(
                                              width: 58,
                                              height: 58,
                                              decoration: s.playerPlayBtnShape == 'minimal'
                                                  ? null
                                                  : BoxDecoration(
                                                      borderRadius: BorderRadius.circular(s.playerPlayBtnShape == 'squircle' ? 20 : 999),
                                                      color: accent,
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: accent.withValues(alpha: 0.36),
                                                          blurRadius: 18,
                                                          offset: const Offset(0, 4),
                                                        ),
                                                      ],
                                                    ),
                                              child: Center(
                                                child: widget.store.loadingTrack
                                                    ? SizedBox(
                                                        width: 22,
                                                        height: 22,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2.2,
                                                          color: s.playerPlayBtnShape == 'minimal'
                                                              ? accent
                                                              : (accent.computeLuminance() > 0.45 ? Colors.black : Colors.white),
                                                        ),
                                                      )
                                                    : KodaVectorIcon(
                                                        widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                                        size: s.playerPlayBtnShape == 'minimal' ? 32 : 25,
                                                        color: s.playerPlayBtnShape == 'minimal'
                                                            ? accent
                                                            : (accent.computeLuminance() > 0.45 ? Colors.black : Colors.white),
                                                      ),
                                              ),
                                            ),
                                          ),
                                          _transportBtn(
                                            icon: KodaIcon.next,
                                            size: 26,
                                            color: fg,
                                            onTap: () => widget.store.nextTrack(userInitiated: true),
                                          ),
                                          if (!_focusMode)
                                            _transportBtn(
                                              icon: KodaIcon.shuffle,
                                              size: 19.5,
                                              color: widget.store.shuffle ? accent : fg3,
                                              onTap: widget.store.toggleShuffle,
                                            )
                                          else
                                            _transportBtn(
                                              icon: KodaIcon.lyrics,
                                              size: 20,
                                              color: fg2,
                                              onTap: _openLyrics,
                                            ),
                                        ],
                                      ),
                                    ),

                                    if (!_focusMode) ...[
                                      const SizedBox(height: 14),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            height: 46,
                                            padding: const EdgeInsets.symmetric(horizontal: 6),
                                            decoration: BoxDecoration(
                                              color: pillBg,
                                              borderRadius: BorderRadius.circular(999),
                                              border: Border.all(color: pillBorder, width: 0.8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _dockIconBtn(
                                                  icon: KodaIcon.plus,
                                                  color: fg2,
                                                  onTap: () => showKodaAddToPlaylistSheet(context, widget.store, track),
                                                ),
                                                _dockIconBtn(
                                                  icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                                                  color: liked ? accent : fg2,
                                                  onTap: () => widget.store.toggleLike(track),
                                                ),
                                                if (downloading)
                                                  SizedBox(
                                                    width: 38,
                                                    height: 38,
                                                    child: Center(
                                                      child: SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 1.8, color: accent)),
                                                    ),
                                                  )
                                                else
                                                  _dockIconBtn(
                                                    icon: saved ? KodaIcon.downloaded : KodaIcon.download,
                                                    color: saved ? accent : fg2,
                                                    onTap: () => widget.store.toggleOfflineDownload(track),
                                                  ),
                                                _dockIconBtn(
                                                  icon: KodaIcon.bookmark,
                                                  color: widget.store.momentsForTrack(track.trackKey).isNotEmpty ? accent : fg2,
                                                  onTap: () => widget.store.addMomentBookmark(
                                                    track,
                                                    widget.store.positionNotifier.value.inSeconds,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            height: 46,
                                            padding: const EdgeInsets.symmetric(horizontal: 6),
                                            decoration: BoxDecoration(
                                              color: pillBg,
                                              borderRadius: BorderRadius.circular(999),
                                              border: Border.all(color: pillBorder, width: 0.8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _dockIconBtn(icon: KodaIcon.lyrics, color: fg2, onTap: _openLyrics),
                                                _dockIconBtn(
                                                  icon: KodaIcon.queue,
                                                  color: fg2,
                                                  onTap: () => showKodaQueueSheet(
                                                    context,
                                                    widget.store,
                                                    onOpenArtist: widget.onOpenArtist,
                                                  ),
                                                ),
                                                _dockIconBtn(
                                                  icon: KodaIcon.sliders,
                                                  color: fxModified ? accent : fg2,
                                                  onTap: () => showKodaFxSheet(context, widget.store),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ] else
                                      const SizedBox(height: 12),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_visibleJamReaction != null)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _jamPulseCtrl,
                              builder: (_, __) {
                                final rx = _visibleJamReaction!;
                                final rxCol = _parseHexColor(rx.colorHex, accent);
                                final t = Curves.easeOutCubic.transform(_jamPulseCtrl.value);
                                final alpha = ((1.0 - t) * 0.55).clamp(0.0, 0.55).toDouble();
                                return Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: RadialGradient(
                                          radius: 0.35 + t * 1.1,
                                          colors: [
                                            rxCol.withValues(alpha: alpha),
                                            rxCol.withValues(alpha: alpha * 0.25),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: MediaQuery.of(context).padding.top + 60,
                                      left: 24,
                                      right: 24,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0E1015).withValues(alpha: 0.88),
                                            borderRadius: BorderRadius.circular(999),
                                            border: Border.all(color: rxCol.withValues(alpha: 0.72), width: 1.0),
                                          ),
                                          child: Text(
                                            rx.lyricLine.isNotEmpty
                                                ? '${rx.senderName}: «${rx.lyricLine}»'
                                                : '${rx.senderName} отправил импульс',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: KodaType.caption(rxCol, size: 12.5, weight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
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
  final String style; // 'needle' | 'line' | 'wave'
  final Color accent;
  final Color railColor;
  final Color needleColor;

  const _KodaScrubberPainter({
    required this.progress,
    required this.expand,
    required this.style,
    required this.accent,
    required this.railColor,
    required this.needleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final cy = size.height * 0.5;
    final thumbX = (progress * w).clamp(1.5, w - 1.5);

    if (style == 'wave') {
      const bars = 46;
      final step = w / bars;
      final bw = (step * 0.54).clamp(2.0, 3.6);
      for (int i = 0; i < bars; i++) {
        final x = i * step + (step - bw) * 0.5;
        final nx = i / bars;
        final h = (5.0 + 11.5 * (0.45 + 0.55 * math.sin(i * 1.15 + 0.4).abs()) * (0.65 + 0.35 * math.sin(nx * math.pi))) * (1.0 + expand * 0.18);
        final passed = x <= thumbX;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, cy - h * 0.5, bw, h), Radius.circular(bw * 0.5)),
          Paint()..color = passed ? accent : railColor,
        );
      }
      return;
    }

    if (style == 'line') {
      final railH = 3.2 + expand * 2.2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - railH * 0.5, w, railH), Radius.circular(railH)),
        Paint()..color = railColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - railH * 0.5, thumbX, railH), Radius.circular(railH)),
        Paint()..color = accent,
      );
      final r = 4.5 + expand * 2.5;
      canvas.drawCircle(Offset(thumbX, cy), r, Paint()..color = needleColor);
      return;
    }

    // Default `needle`: Signature KODA hardware ruler ticks + needle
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
                ? accent.withValues(alpha: (isMajor ? 0.58 : 0.28) * expand)
                : needleColor.withValues(alpha: (isMajor ? 0.24 : 0.11) * expand)
            ..strokeWidth = 1.0
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final railH = 2.6 + expand * 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - railH * 0.5, w, railH), Radius.circular(railH)),
      Paint()..color = railColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - railH * 0.5, thumbX, railH), Radius.circular(railH)),
      Paint()..color = accent,
    );

    final needleH = 10.5 + expand * 7.0;
    final needleW = 2.8 + expand * 0.8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(thumbX, cy), width: needleW, height: needleH),
        Radius.circular(needleW * 0.5),
      ),
      Paint()..color = needleColor,
    );
  }

  @override
  bool shouldRepaint(covariant _KodaScrubberPainter old) =>
      old.progress != progress || old.expand != expand || old.accent != accent || old.style != style;
}

class _OledVinylPainter extends CustomPainter {
  final Color accent;
  const _OledVinylPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * 0.5;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF17181C), Color(0xFF0A0B0D), Color(0xFF14161A)],
          stops: [0.0, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    canvas.drawCircle(
      center,
      r - 1,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.11),
            Colors.white.withValues(alpha: 0.0),
            accent.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.18, 0.42, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (int i = 0; i < 14; i++) {
      final gr = r * (0.52 + i * 0.032);
      groovePaint.color = Colors.white.withValues(alpha: i % 3 == 0 ? 0.085 : 0.04);
      canvas.drawCircle(center, gr, groovePaint);
    }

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
  bool shouldRepaint(covariant _OledVinylPainter old) => old.accent != accent;
}
