import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'lyrics_screen.dart';

class FullPlayerScreen extends StatefulWidget {
  final KodaAppState appState;
  const FullPlayerScreen({super.key, required this.appState});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> with SingleTickerProviderStateMixin {
  double? _sliderDragValue;
  double _dragOffsetY = 0.0;
  bool _isDraggingSheet = false;
  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;

  String _extrasForKey = '';
  bool _loadingSimilar = false;
  List<KodaTrack> _similarTracks = [];
  Map<String, String> _participantPics = {};

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
    widget.appState.addListener(_syncExtras);
    _syncExtras();
  }

  @override
  void dispose() {
    widget.appState.removeListener(_syncExtras);
    _snapCtrl.dispose();
    super.dispose();
  }

  void _syncExtras() {
    final track = widget.appState.currentTrack;
    if (track == null || track.trackKey == _extrasForKey) return;
    _extrasForKey = track.trackKey;
    _loadExtrasFor(track);
  }

  Future<void> _loadExtrasFor(KodaTrack track) async {
    if (mounted) {
      setState(() {
        _loadingSimilar = true;
        _similarTracks = [];
        _participantPics = {
          for (final a in track.artists)
            if (widget.appState.cachedArtistPicture(a) != null)
              a.toLowerCase(): widget.appState.cachedArtistPicture(a)!,
        };
      });
    }
    final res = await Future.wait([
      widget.appState.ensureArtistPictures(track.artists),
      widget.appState.getSimilarTracksFor(track),
    ]);
    if (!mounted || track.trackKey != _extrasForKey) return;
    setState(() {
      _participantPics = res[0] as Map<String, String>;
      _similarTracks = res[1] as List<KodaTrack>;
      _loadingSimilar = false;
    });
  }

  void _onDragStart(DragStartDetails details) {
    _snapCtrl.stop();
    setState(() => _isDraggingSheet = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = (_dragOffsetY + details.delta.dy).clamp(0.0, 620.0);
    setState(() => _dragOffsetY = next);
  }

  void _onDragEnd(DragEndDetails details) {
    setState(() => _isDraggingSheet = false);
    final velocity = details.primaryVelocity ?? 0.0;
    if (_dragOffsetY > 115 || velocity > 480) {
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

  void _openQueueSheet(BuildContext context) {
    widget.appState.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.35,
          expand: false,
          builder: (_, scrollCtrl) {
            return AnimatedBuilder(
              animation: widget.appState,
              builder: (_, __) {
                final q = widget.appState.queue;
                return Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Очередь (${q.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Готово', style: TextStyle(color: KodaColors.lime)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        itemCount: q.length,
                        itemBuilder: (_, idx) => KodaTrackTile(
                          track: q[idx],
                          appState: widget.appState,
                          onTap: () => widget.appState.playQueueAt(idx),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _openAddToPlaylistSheet(BuildContext context, KodaTrack track) {
    widget.appState.hapticLight();
    final newPlCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Добавить в плейлист', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: newPlCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 14.5),
                      decoration: InputDecoration(
                        hintText: 'Новый плейлист...',
                        hintStyle: const TextStyle(color: KodaColors.text3),
                        filled: true,
                        fillColor: KodaColors.surface2,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: KodaColors.lime,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onPressed: () {
                      if (newPlCtrl.text.trim().isNotEmpty) {
                        widget.appState.createPlaylist(newPlCtrl.text, initialTrack: track);
                        Navigator.pop(ctx);
                      }
                    },
                    child: const Text('Создать', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              if (widget.appState.playlists.isNotEmpty) ...[
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: widget.appState.playlists.length,
                    itemBuilder: (_, idx) {
                      final pl = widget.appState.playlists[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: TrackCoverArt(url: pl.cover, size: 44, radius: 10),
                        title: Text(pl.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(pluralTracksRu(pl.tracks.length), style: const TextStyle(fontSize: 12, color: KodaColors.text2)),
                        trailing: const KodaVectorIcon(KodaIconType.addPlaylist, size: 18, color: KodaColors.lime),
                        onTap: () {
                          widget.appState.addTrackToPlaylist(pl.id, track);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openLyrics(BuildContext context) {
    widget.appState.hapticLight();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) => LyricsScreen(appState: widget.appState),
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
    final screenH = MediaQuery.of(context).size.height;
    final dragRatio = (_dragOffsetY / (screenH * 0.55)).clamp(0.0, 1.0);
    final cornerRadius = dragRatio * 34.0;
    final sheetScale = 1.0 - dragRatio * 0.04;

    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final track = widget.appState.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final liked = widget.appState.isLiked(track);
        final saved = widget.appState.isOfflineSaved(track);
        final downloading = widget.appState.isDownloading(track);
        final fx = widget.appState.fxMode;
        final fxLabel = fx == 'normal' ? 'FX' : (fx == 'slowed' ? 'Slowed' : 'Sped');
        final ambientOn = widget.appState.settings.ambient;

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
                  color: const Color(0xFF08080B),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (ambientOn && track.cover.startsWith('http'))
                        Opacity(
                          opacity: 0.28,
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
                            child: CachedNetworkImage(
                              imageUrl: track.cover,
                              httpHeaders: kImageHeaders,
                              fit: BoxFit.cover,
                              memCacheWidth: 180,
                              errorWidget: (_, __, ___) => const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.22),
                              Colors.black.withValues(alpha: 0.80),
                              const Color(0xFF07070A),
                            ],
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Column(
                          children: [
                            // Sticky Interactive Drag Header (smooth pull-to-dismiss!)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onVerticalDragStart: _onDragStart,
                              onVerticalDragUpdate: _onDragUpdate,
                              onVerticalDragEnd: _onDragEnd,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 4.5,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: _isDraggingSheet ? 0.6 : 0.28),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        _circleBtn(
                                          child: const Icon(CupertinoIcons.chevron_down, size: 18, color: Colors.white),
                                          onTap: () => Navigator.of(context).pop(),
                                        ),
                                        Expanded(
                                          child: Text(
                                            widget.appState.playContext,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: KodaColors.text2,
                                            ),
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _circleBtn(
                                              child: downloading
                                                  ? const SizedBox(
                                                      width: 15,
                                                      height: 15,
                                                      child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
                                                    )
                                                  : KodaVectorIcon(
                                                      saved ? KodaIconType.downloaded : KodaIconType.download,
                                                      size: 16,
                                                      color: saved ? KodaColors.lime : Colors.white,
                                                    ),
                                              onTap: () => widget.appState.toggleOfflineDownload(track),
                                            ),
                                            const SizedBox(width: 7),
                                            _circleBtn(
                                              child: const KodaVectorIcon(KodaIconType.share, size: 16, color: Colors.white),
                                              onTap: () {
                                                Clipboard.setData(ClipboardData(text: '${track.artistsDisplay} — ${track.title} | KODA Music'));
                                                widget.appState.hapticLight();
                                                widget.appState.showStatus('Трек скопирован для отправки');
                                              },
                                            ),
                                            const SizedBox(width: 7),
                                            _circleBtn(
                                              child: const KodaVectorIcon(KodaIconType.addPlaylist, size: 17, color: Colors.white),
                                              onTap: () => _openAddToPlaylistSheet(context, track),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Scrollable player body (Cover + Controls + Track Participants + Similar Tracks!)
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(24, 6, 24, 44),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Swipe down on artwork area also dismisses smoothly!
                                    GestureDetector(
                                      onVerticalDragStart: _onDragStart,
                                      onVerticalDragUpdate: _onDragUpdate,
                                      onVerticalDragEnd: _onDragEnd,
                                      child: Center(
                                        child: AnimatedScale(
                                          scale: widget.appState.isPlaying ? 1.0 : 0.90,
                                          duration: const Duration(milliseconds: 280),
                                          curve: Curves.easeOutCubic,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(maxWidth: 310, maxHeight: 310),
                                            child: AspectRatio(
                                              aspectRatio: 1,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(24),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black.withValues(alpha: widget.appState.isPlaying ? 0.72 : 0.45),
                                                      blurRadius: widget.appState.isPlaying ? 44 : 22,
                                                      offset: const Offset(0, 18),
                                                    ),
                                                  ],
                                                ),
                                                child: TrackCoverArt(url: track.cover, size: 310, radius: 24, fallbackArtist: track.primaryArtist, fallbackTitle: track.title),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Title + Clickable Artists + Like
                                    Row(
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
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.4,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              GestureDetector(
                                                onTap: () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) => ArtistScreen(
                                                        artistName: track.primaryArtist,
                                                        initialPicture: _participantPics[track.primaryArtist.toLowerCase()] ?? '',
                                                        appState: widget.appState,
                                                      ),
                                                    ),
                                                  );
                                                },
                                                child: Text(
                                                  track.artistsDisplay,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w500,
                                                    color: KodaColors.text2,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => widget.appState.toggleLike(track),
                                          icon: Icon(
                                            liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                                            size: 26,
                                            color: liked ? KodaColors.lime : KodaColors.text2,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    // High-frequency seek bar
                                    ValueListenableBuilder<Duration>(
                                      valueListenable: widget.appState.positionNotifier,
                                      builder: (_, pos, __) {
                                        final durSec = widget.appState.durationNotifier.value.inSeconds > 0
                                            ? widget.appState.durationNotifier.value.inSeconds
                                            : (track.duration > 0 ? track.duration : 1);
                                        final posSec = pos.inSeconds.clamp(0, durSec);
                                        final sliderVal = _sliderDragValue ?? (posSec / durSec).clamp(0.0, 1.0);
                                        return Column(
                                          children: [
                                            Slider(
                                              value: sliderVal,
                                              onChanged: (v) => setState(() => _sliderDragValue = v),
                                              onChangeEnd: (v) {
                                                setState(() => _sliderDragValue = null);
                                                widget.appState.seekTo(Duration(seconds: (v * durSec).round()));
                                              },
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4),
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text(formatDurationSec((sliderVal * durSec).round()), style: const TextStyle(fontSize: 11.5, color: KodaColors.text3)),
                                                  Text(formatDurationSec(durSec), style: const TextStyle(fontSize: 11.5, color: KodaColors.text3)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),

                                    const SizedBox(height: 14),

                                    // Transport controls
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          onPressed: widget.appState.toggleShuffle,
                                          icon: Icon(
                                            CupertinoIcons.shuffle,
                                            size: 21,
                                            color: widget.appState.shuffle ? KodaColors.lime : KodaColors.text2,
                                          ),
                                        ),
                                        KodaTapScale(
                                          scale: 0.88,
                                          onTap: widget.appState.previousTrack,
                                          child: const Padding(
                                            padding: EdgeInsets.all(8),
                                            child: KodaVectorIcon(KodaIconType.prev, size: 28, color: Colors.white),
                                          ),
                                        ),
                                        KodaTapScale(
                                          scale: 0.90,
                                          onTap: widget.appState.togglePlayPause,
                                          child: Container(
                                            width: 68,
                                            height: 68,
                                            decoration: const BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Center(
                                              child: widget.appState.loadingTrack
                                                  ? const SizedBox(
                                                      width: 24,
                                                      height: 24,
                                                      child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.black),
                                                    )
                                                  : KodaVectorIcon(
                                                      widget.appState.isPlaying ? KodaIconType.pause : KodaIconType.play,
                                                      size: 28,
                                                      color: Colors.black,
                                                    ),
                                            ),
                                          ),
                                        ),
                                        KodaTapScale(
                                          scale: 0.88,
                                          onTap: widget.appState.nextTrack,
                                          child: const Padding(
                                            padding: EdgeInsets.all(8),
                                            child: KodaVectorIcon(KodaIconType.next, size: 28, color: Colors.white),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: widget.appState.toggleRepeat,
                                          icon: Icon(
                                            CupertinoIcons.repeat,
                                            size: 21,
                                            color: widget.appState.repeat ? KodaColors.lime : KodaColors.text2,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 22),

                                    // 4 Crisp Action Pills
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _actionPill(
                                            icon: KodaIconType.lyrics,
                                            label: 'Текст',
                                            active: false,
                                            onTap: () => _openLyrics(context),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _actionPill(
                                            icon: KodaIconType.queue,
                                            label: 'Очередь',
                                            active: false,
                                            onTap: () => _openQueueSheet(context),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _actionPill(
                                            icon: KodaIconType.fx,
                                            label: fxLabel,
                                            active: fx != 'normal',
                                            onTap: widget.appState.cycleFx,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _actionPill(
                                            icon: KodaIconType.dislike,
                                            label: 'Мимо',
                                            active: false,
                                            onTap: widget.appState.dislikeCurrentTrack,
                                          ),
                                        ),
                                      ],
                                    ),

                                    // ==================== SECTION 1: УЧАСТНИКИ ТРЕКА ====================
                                    const SizedBox(height: 28),
                                    const Text(
                                      'Участники трека',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      height: 112,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: track.artists.length,
                                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                                        itemBuilder: (context, idx) {
                                          final aName = track.artists[idx];
                                          final pic = _participantPics[aName.toLowerCase()] ?? '';
                                          return KodaTapScale(
                                            onTap: () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) => ArtistScreen(
                                                    artistName: aName,
                                                    initialPicture: pic,
                                                    appState: widget.appState,
                                                  ),
                                                ),
                                              );
                                            },
                                            child: SizedBox(
                                              width: 82,
                                              child: Column(
                                                children: [
                                                  ClipOval(
                                                    child: Container(
                                                      width: 72,
                                                      height: 72,
                                                      decoration: BoxDecoration(
                                                        color: KodaColors.surface2,
                                                        border: Border.all(color: KodaColors.border),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: pic.startsWith('http')
                                                          ? CachedNetworkImage(imageUrl: pic, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 200)
                                                          : Center(
                                                              child: Text(
                                                                aName.substring(0, aName.length >= 2 ? 2 : 1).toUpperCase(),
                                                                style: const TextStyle(fontWeight: FontWeight.w800, color: KodaColors.text2),
                                                              ),
                                                            ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    aName,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                                  ),
                                                  const Text(
                                                    'Артист',
                                                    style: TextStyle(fontSize: 10.5, color: KodaColors.text3),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),

                                    // ==================== SECTION 2: ПОХОЖИЕ ТРЕКИ ====================
                                    const SizedBox(height: 20),
                                    const Text(
                                      'Похожие треки',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 8),
                                    if (_loadingSimilar)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 20),
                                        child: Center(
                                          child: SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
                                          ),
                                        ),
                                      )
                                    else if (_similarTracks.isEmpty)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 12),
                                        child: Text('Похожие треки пока не найдены', style: TextStyle(fontSize: 13, color: KodaColors.text2)),
                                      )
                                    else
                                      Column(
                                        children: List.generate(_similarTracks.length, (i) {
                                          return KodaTrackTile(
                                            track: _similarTracks[i],
                                            appState: widget.appState,
                                            onTap: () => widget.appState.playTracks(
                                              _similarTracks,
                                              i,
                                              contextLabel: 'Похожие • ${track.title}',
                                            ),
                                          );
                                        }),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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

  Widget _circleBtn({required Widget child, required VoidCallback onTap}) {
    return KodaTapScale(
      scale: 0.90,
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: KodaColors.surface2.withValues(alpha: 0.85),
          shape: BoxShape.circle,
          border: Border.all(color: KodaColors.border),
        ),
        child: Center(child: child),
      ),
    );
  }

  Widget _actionPill({
    required KodaIconType icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
    bool loading = false,
  }) {
    return KodaTapScale(
      scale: 0.93,
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: active ? KodaColors.lime.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? KodaColors.lime.withValues(alpha: 0.35) : KodaColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
              )
            else
              KodaVectorIcon(icon, size: 18, color: active ? KodaColors.lime : KodaColors.text2),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? KodaColors.lime : KodaColors.text2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
