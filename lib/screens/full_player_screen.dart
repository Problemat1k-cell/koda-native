import 'dart:math' as math;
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
import 'connect_screen.dart';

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
    _snapCtrl.addListener(() {
      if (mounted && _snapAnim != null) setState(() => _dragOffsetY = _snapAnim!.value);
    });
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
    _sliderDragValue = null;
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
    try {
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
    } catch (_) {
      if (mounted && track.trackKey == _extrasForKey) setState(() => _loadingSimilar = false);
    }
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
    );
    _snapCtrl.forward(from: 0.0);
  }

  void _openQueueSheet(BuildContext context) {
    final app = widget.appState;
    app.hapticLight();
    showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(initialChildSize: .72, maxChildSize: .95, minChildSize: .4, expand: false,
        builder: (_, controller) => AnimatedBuilder(animation: app, builder: (context, _) {
          final q = app.queue;
          final now = app.queueIndex;
          final upcoming = q.length - now - 1;
          final p = KodaPalette.of(context);
          return SafeArea(child: Column(children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Row(children: [
              Expanded(child: Text('Очередь · $upcoming далее', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
              TextButton(onPressed: upcoming > 0 ? app.clearUpcoming : null, child: const Text('Очистить')),
            ])),
            if (q.isNotEmpty && now < q.length) Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 8), child: Container(
              decoration: BoxDecoration(color: p.lime.withValues(alpha: .10), borderRadius: BorderRadius.circular(16)),
              child: ListTile(leading: TrackCoverArt(url: q[now].cover, size: 46), title: Text(q[now].title, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text('Сейчас · ${q[now].artistsDisplay}', maxLines: 1, overflow: TextOverflow.ellipsis), trailing: Icon(Icons.equalizer, color: p.lime)),
            )),
            Expanded(child: upcoming <= 0 ? const Center(child: Text('Больше нет треков в очереди')) : ListView.builder(controller: controller, padding: const EdgeInsets.only(bottom: 12), itemCount: upcoming, itemBuilder: (_, i) {
              final idx = now + 1 + i;
              final t = q[idx];
              return ListTile(onTap: () => app.playQueueAt(idx), leading: TrackCoverArt(url: t.cover, size: 45, fallbackArtist: t.primaryArtist, fallbackTitle: t.title), title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(t.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis), trailing: PopupMenuButton<String>(tooltip: 'Управление очередью', onSelected: (v) { if (v == 'up') app.moveUpcoming(idx, -1); if (v == 'down') app.moveUpcoming(idx, 1); if (v == 'remove') app.removeUpcoming(idx); }, itemBuilder: (_) => [
                PopupMenuItem(value: 'up', enabled: i > 0, child: const Text('Выше')),
                PopupMenuItem(value: 'down', enabled: i < upcoming - 1, child: const Text('Ниже')),
                const PopupMenuItem(value: 'remove', child: Text('Убрать')),
              ]));
            })),
          ]));
        })),
    );
  }

  void _openSleepSheet(BuildContext context) {
    final app = widget.appState;
    showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true, children: [
      const ListTile(title: Text('Таймер сна', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), subtitle: Text('Музыка автоматически остановится')),
      for (final m in [15, 30, 45, 60, 90]) ListTile(leading: const Icon(Icons.timer_outlined), title: Text('$m минут'), trailing: app.sleepMinutes == m ? const Icon(Icons.check) : null, onTap: () { app.setSleepTimer(m); Navigator.pop(ctx); }),
      ListTile(leading: const Icon(Icons.music_note), title: const Text('В конце текущего трека'), trailing: app.sleepAtEnd ? const Icon(Icons.check) : null, onTap: () { app.sleepAfterTrack(); Navigator.pop(ctx); }),
      ListTile(leading: const Icon(Icons.timer_off_outlined), title: const Text('Выключить'), onTap: () { app.setSleepTimer(0); Navigator.pop(ctx); }),
    ])));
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

        return Theme(
          data: buildKodaTheme(KodaPalette.dark),
          child: Material(
          color: Colors.transparent,
          child: Transform.translate(
            offset: Offset(0, _dragOffsetY),
            child: Transform.scale(
              scale: sheetScale,
              alignment: Alignment.topCenter,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(cornerRadius)),
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF111923), Color(0xFF080A0F), Color(0xFF050609)],
                    ),
                  ),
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
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            widget.appState.playContext,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              letterSpacing: .2,
                                              fontWeight: FontWeight.w700,
                                              color: KodaColors.text2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        _circleBtn(
                                          child: downloading
                                              ? const SizedBox(
                                                  width: 15,
                                                  height: 15,
                                                  child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
                                                )
                                              : Icon(
                                                  saved ? Icons.download_done_rounded : Icons.download_rounded,
                                                  size: 19,
                                                  color: saved ? KodaColors.lime : Colors.white,
                                                ),
                                          onTap: () => widget.appState.toggleOfflineDownload(track),
                                        ),
                                        const SizedBox(width: 7),
                                        _circleBtn(
                                          child: const Icon(Icons.playlist_add_rounded, size: 20, color: Colors.white),
                                          onTap: () => _openAddToPlaylistSheet(context, track),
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
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: math.min(MediaQuery.sizeOf(context).width - 48, screenH * .36),
                                            maxHeight: math.min(MediaQuery.sizeOf(context).width - 48, screenH * .36),
                                          ),
                                          child: AspectRatio(
                                            aspectRatio: 1,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(24),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withValues(alpha: .42),
                                                    blurRadius: 28,
                                                    offset: const Offset(0, 18),
                                                  ),
                                                ],
                                              ),
                                              child: TrackCoverArt(
                                                url: track.cover,
                                                size: math.min(MediaQuery.sizeOf(context).width - 48, screenH * .36),
                                                radius: 24,
                                                fallbackArtist: track.primaryArtist,
                                                fallbackTitle: track.title,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),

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
                                                  fontSize: 23,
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
                                              onChanged: widget.appState.loadingTrack ? null : (v) => setState(() => _sliderDragValue = v),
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

                                    // Secondary player actions stay compact so the main controls remain visible.
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: KodaColors.surface.withValues(alpha: .72),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: KodaColors.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: _dockButton(
                                              icon: Icons.lyrics_rounded,
                                              label: 'Текст',
                                              active: false,
                                              onTap: () => _openLyrics(context),
                                            ),
                                          ),
                                          Expanded(
                                            child: _dockButton(
                                              icon: Icons.queue_music_rounded,
                                              label: 'Очередь',
                                              active: false,
                                              onTap: () => _openQueueSheet(context),
                                            ),
                                          ),
                                          Expanded(
                                            child: _dockButton(
                                              icon: Icons.graphic_eq_rounded,
                                              label: fxLabel,
                                              active: fx != 'normal',
                                              onTap: widget.appState.cycleFx,
                                            ),
                                          ),
                                          Expanded(
                                            child: _dockButton(
                                              icon: Icons.heart_broken_rounded,
                                              label: 'Мимо',
                                              active: false,
                                              onTap: widget.appState.dislikeCurrentTrack,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 12),
                                    Row(children: [
                                      Expanded(child: _wideActionButton(
                                        icon: Icons.devices_rounded,
                                        label: 'Устройства',
                                        onTap: () => openKodaConnect(context, widget.appState),
                                      )),
                                      const SizedBox(width: 8),
                                      Expanded(child: _wideActionButton(
                                        icon: Icons.bedtime_outlined,
                                        label: widget.appState.sleepAtEnd ? 'До конца' : widget.appState.sleepMinutes > 0 ? '${widget.appState.sleepMinutes} мин' : 'Таймер',
                                        accent: widget.appState.sleepAtEnd || widget.appState.sleepMinutes > 0,
                                        onTap: () => _openSleepSheet(context),
                                      )),
                                    ]),
                                    // ==================== SECTION 1: УЧАСТНИКИ ТРЕКА ====================
                                    const SizedBox(height: 28),
                                    const Text(
                                      'Участники трека',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      height: 122,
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
                                              width: 96,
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
                                                                aName.isEmpty ? '?' : aName.substring(0, aName.length >= 2 ? 2 : 1).toUpperCase(),
                                                                style: const TextStyle(fontWeight: FontWeight.w800, color: KodaColors.text2),
                                                              ),
                                                            ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    aName,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w600),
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
        ));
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

  Widget _dockButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return KodaTapScale(
      scale: 0.92,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 58,
        decoration: BoxDecoration(
          color: active ? KodaColors.lime.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 21, color: active ? KodaColors.lime : Colors.white.withValues(alpha: 0.85)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: active ? KodaColors.lime : Colors.white.withValues(alpha: 0.62),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wideActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool accent = false,
  }) {
    return KodaTapScale(
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: accent ? KodaColors.lime.withValues(alpha: .13) : KodaColors.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: accent ? KodaColors.lime.withValues(alpha: .5) : KodaColors.borderHi),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: accent ? KodaColors.lime : KodaColors.text2),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: accent ? KodaColors.lime : Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
