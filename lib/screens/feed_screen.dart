import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import '../widgets/signal_art.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';
import 'wave_studio_screen.dart';

/// Home feed with a deliberately small visual vocabulary. Content gets the
/// attention, while every action stays reachable with one tap.
class FeedScreen extends StatelessWidget {
  final KodaAppState appState;
  const FeedScreen({super.key, required this.appState});

  void _openWaveStudio(BuildContext context) {
    appState.hapticLight();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WaveStudioScreen(appState: appState)));
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final mood = appState.currentMoodPreset;
    final waveActive = appState.currentTrack != null && appState.playContext.startsWith('Моя волна');
    final wavePlaying = appState.isPlaying && waveActive;
    final recents = appState.history.take(10).toList();
    final waveTracks = appState.waveTracks;

    return RefreshIndicator(
      color: p.lime,
      backgroundColor: p.surface,
      onRefresh: () => appState.refreshWave(startPlayback: false),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(child: _homeHeader(context, p)),
          SliverToBoxAdapter(child: _quickAccessRail(p)),
          SliverToBoxAdapter(child: _mixRail(context, p)),
          SliverToBoxAdapter(child: _waveCard(context, p, mood: mood, waveActive: waveActive, wavePlaying: wavePlaying)),
          if (recents.isNotEmpty) SliverToBoxAdapter(child: _recentRail(p, recents)),
          SliverToBoxAdapter(child: _sectionHeader(p, 'Сцена', trailing: _sceneSwitcher(p))),
          SliverToBoxAdapter(child: _sceneRail(context, p)),
          SliverToBoxAdapter(child: _sectionHeader(p, 'Подборки')),
          SliverToBoxAdapter(child: _collectionsGrid(context, p)),
          if (appState.approvedReleases.isNotEmpty) ...[
            SliverToBoxAdapter(child: _sectionHeader(p, 'Релизы KODA', count: appState.approvedReleases.length)),
            SliverToBoxAdapter(child: _releaseRail(p)),
          ],
          SliverToBoxAdapter(child: _sectionHeader(p, 'Треки для тебя')),
          if (waveTracks.isEmpty && appState.loadingWave)
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: p.lime))))
          else if (waveTracks.isEmpty)
            SliverToBoxAdapter(child: _emptyState(p, 'Поток пока пуст', 'Обнови волну или выбери другой жанр'))
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, index) => KodaTrackTile(
                    track: waveTracks[index],
                    appState: appState,
                    onTap: () => appState.playTracks(waveTracks, index, contextLabel: 'Моя волна • ${mood.label}'),
                  ),
                  childCount: waveTracks.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _homeHeader(BuildContext context, KodaPalette p) {
    final name = appState.profile?.displayName.trim();
    final greeting = (name == null || name.isEmpty) ? 'Твоя музыка' : 'Привет, ${name.split(' ').first}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting, style: TextStyle(color: p.text2, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Для тебя', style: TextStyle(color: p.text, fontSize: 31, height: 1.0, letterSpacing: -.9, fontWeight: FontWeight.w800)),
          ])),
          _smallAction(p, icon: Icons.tune_rounded, label: 'Настроить', onTap: () => _openWaveStudio(context)),
        ],
      ),
    );
  }

  Widget _quickAccessRail(KodaPalette p) {
    final offline = appState.offline.records.map((r) => r.track).toList();
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
        children: [
          _accessCard(p, width: 178, icon: CupertinoIcons.heart_fill, title: 'Мне нравится', subtitle: pluralTracksRu(appState.likes.length), color: const Color(0xFFFF6B8A), onTap: () => appState.likes.isEmpty ? appState.showStatus('Добавь любимые треки') : appState.playTracks(appState.likes, 0, contextLabel: 'Мне нравится')),
          const SizedBox(width: 10),
          _accessCard(p, width: 178, icon: Icons.download_done_rounded, title: 'Офлайн', subtitle: pluralTracksRu(offline.length), color: const Color(0xFF67C7FF), onTap: () => offline.isEmpty ? appState.showStatus('Пока нет загрузок') : appState.playTracks(offline, 0, contextLabel: 'Офлайн')),
          const SizedBox(width: 10),
          _accessCard(p, width: 178, icon: Icons.history_rounded, title: 'История', subtitle: pluralTracksRu(appState.history.length), color: const Color(0xFFB88CFF), onTap: () => appState.history.isEmpty ? appState.showStatus('История пока пуста') : appState.playTracks(appState.history, 0, contextLabel: 'История')),
        ],
      ),
    );
  }

  Widget _accessCard(KodaPalette p, {required double width, required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap}) {
    return KodaTapScale(
      scale: .97,
      onTap: onTap,
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.border)),
        child: Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 20, color: color)),
          const SizedBox(width: 10),
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontSize: 13.5, fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text2, fontSize: 11.5))])),
        ]),
      ),
    );
  }

  Widget _mixRail(BuildContext context, KodaPalette p) {
    const mixes = [
      ('Ночной вайб', 'Мягкий бас', 'night', 'assets/art/col_night.jpg'),
      ('Фонк на максимум', 'Громче и быстрее', 'phonk', 'assets/art/gen_phonk.jpg'),
      ('В дорогу', 'Ритм без пауз', 'drive', 'assets/art/col_drive.jpg'),
      ('Спокойный вечер', 'Без суеты', 'chill', 'assets/art/col_focus.jpg'),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text('Быстрые миксы', style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.w800))),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: mixes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final mix = mixes[index];
              return KodaTapScale(
                onTap: () {
                  appState.setMood(mix.$3, playNow: false);
                  appState.refreshWave(startPlayback: true);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: SizedBox(
                    width: 174,
                    child: Stack(fit: StackFit.expand, children: [
                      Image.asset(mix.$4, fit: BoxFit.cover),
                      DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: .05), Colors.black.withValues(alpha: .84)]))),
                      Positioned(left: 12, right: 12, bottom: 11, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(mix.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(mix.$2, style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 11.5))])),
                      Positioned(top: 10, right: 10, child: Container(width: 28, height: 28, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle), child: Icon(Icons.play_arrow_rounded, size: 18, color: p.bg))),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _waveCard(BuildContext context, KodaPalette p, {required KodaMoodPreset mood, required bool waveActive, required bool wavePlaying}) {
    final filters = appState.waveFilters;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.surface2, p.surface]), borderRadius: BorderRadius.circular(24), border: Border.all(color: p.borderHi), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 22, offset: const Offset(0, 10))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Row(children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle)), const SizedBox(width: 8), Text('Моя волна', style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w800))])), _smallAction(p, icon: Icons.tune_rounded, label: filters.activeCount > 0 ? '${filters.activeCount}' : 'Настроить', onTap: () => _openWaveStudio(context), compact: true)]),
          const SizedBox(height: 12),
          KodaSignalArt(mood: mood.id),
          const SizedBox(height: 12),
          Text(mood.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text2, fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: [
            KodaTapScale(scale: .9, onTap: () { if (waveActive) { appState.togglePlayPause(); } else if (appState.waveTracks.isNotEmpty) { appState.playTracks(appState.waveTracks, 0, contextLabel: 'Моя волна • ${mood.label}'); } else { appState.refreshWave(startPlayback: true); } }, child: Container(width: 52, height: 52, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle), child: Center(child: appState.loadingWave && appState.waveTracks.isEmpty ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.bg)) : KodaVectorIcon(wavePlaying ? KodaIconType.pause : KodaIconType.play, size: 22, color: p.bg)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(wavePlaying ? 'Пауза' : waveActive ? 'Продолжить' : 'Слушать волну', style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(filters.proEnabled ? '${filters.bpm} BPM · открытий ${filters.discovery}%' : 'Поток под твой вкус', style: TextStyle(color: p.text2, fontSize: 12))])),
            KodaTapScale(onTap: () => appState.refreshWave(startPlayback: wavePlaying), child: Container(width: 42, height: 42, decoration: BoxDecoration(color: p.surface3, shape: BoxShape.circle, border: Border.all(color: p.borderHi)), child: appState.loadingWave ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.lime)) : Icon(CupertinoIcons.refresh, size: 18, color: p.lime))),
          ]),
          const SizedBox(height: 12),
          SizedBox(height: 34, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), itemCount: KodaAppState.moods.length, separatorBuilder: (_, __) => const SizedBox(width: 7), itemBuilder: (_, index) { final m = KodaAppState.moods[index]; final active = appState.selectedMood == m.id; return GestureDetector(onTap: () => appState.setMood(m.id, playNow: wavePlaying), child: AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(horizontal: 13), alignment: Alignment.center, decoration: BoxDecoration(color: active ? p.text : p.surface3, borderRadius: BorderRadius.circular(999), border: Border.all(color: active ? p.text : p.border)), child: Text(m.label, style: TextStyle(color: active ? p.bg : p.text2, fontSize: 12.5, fontWeight: FontWeight.w700)))); }))
        ]),
      ),
    );
  }

  Widget _recentRail(KodaPalette p, List<KodaTrack> tracks) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionHeader(p, 'Недавно слушали'),
      SizedBox(height: 177, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: tracks.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, index) { final track = tracks[index]; return KodaTapScale(onTap: () => appState.playTracks(tracks, index, contextLabel: 'История'), child: SizedBox(width: 122, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Stack(alignment: Alignment.bottomRight, children: [TrackCoverArt(url: track.cover, size: 122, radius: 16, fallbackArtist: track.primaryArtist, fallbackTitle: track.title), Container(margin: const EdgeInsets.all(8), width: 31, height: 31, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle), child: Icon(Icons.play_arrow_rounded, color: p.bg, size: 17))]), const SizedBox(height: 7), Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w800)), Text(track.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text2, fontSize: 11.5))]))); }))
    ]);
  }

  Widget _sectionHeader(KodaPalette p, String title, {Widget? trailing, int? count}) {
    return Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 10), child: Row(children: [Expanded(child: Text(title, style: TextStyle(color: p.text, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.3))), if (count != null) Text('$count', style: TextStyle(color: p.lime, fontSize: 13, fontWeight: FontWeight.w800)), if (trailing != null) trailing]));
  }

  Widget _sceneSwitcher(KodaPalette p) {
    return Row(children: [_regionTab(p, 'RU', appState.sceneRegion == 'RU', () => appState.setSceneRegion('RU')), const SizedBox(width: 12), _regionTab(p, 'GLOBAL', appState.sceneRegion == 'GLOBAL', () => appState.setSceneRegion('GLOBAL'))]);
  }

  Widget _regionTab(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: Text(label, style: TextStyle(color: active ? p.text : p.text3, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .4)));
  }

  Widget _sceneRail(BuildContext context, KodaPalette p) {
    final artists = appState.currentScene;
    return SizedBox(height: 190, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: artists.length, separatorBuilder: (_, __) => const SizedBox(width: 11), itemBuilder: (_, index) { final artist = artists[index]; return KodaTapScale(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ArtistScreen(artistName: artist.name, initialPicture: artist.picture, appState: appState))), child: SizedBox(width: 136, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ClipRRect(borderRadius: BorderRadius.circular(18), child: Container(width: 136, height: 142, color: p.surface2, child: artist.picture.startsWith('http') ? CachedNetworkImage(imageUrl: artist.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 320) : Center(child: Text(artist.name.substring(0, math.min(2, artist.name.length)).toUpperCase(), style: TextStyle(color: p.text3, fontSize: 26, fontWeight: FontWeight.w800))))), const SizedBox(height: 7), Text(artist.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontSize: 13.5, fontWeight: FontWeight.w800)), Text(artist.genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text2, fontSize: 11.5))]))); }));
  }

  Widget _collectionsGrid(BuildContext context, KodaPalette p) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: appState.collections.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.42), itemBuilder: (_, index) { final col = appState.collections[index]; return KodaTapScale(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlaylistScreen(title: col.title, subtitle: col.tag, cover: col.cover, tracks: const [], loader: () => appState.api.fetchCollectionTracks(col.queries), appState: appState))), child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Stack(fit: StackFit.expand, children: [Image.asset(const ['assets/art/col_night.jpg', 'assets/art/col_drive.jpg', 'assets/art/col_focus.jpg', 'assets/art/col_under.jpg'][index % 4], fit: BoxFit.cover), DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: .86)]))), Positioned(left: 12, right: 12, bottom: 11, child: Text(col.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)))]))); }));
  }

  Widget _releaseRail(KodaPalette p) {
    final releases = appState.approvedReleases;
    final tracks = releases.map((r) => r.toTrack()).toList();
    return SizedBox(height: 184, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: releases.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, index) { final release = releases[index]; return KodaTapScale(onTap: () => appState.playTracks(tracks, index, contextLabel: 'Релизы KODA'), child: SizedBox(width: 132, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [TrackCoverArt(url: release.coverUrl, size: 132, radius: 16, fallbackArtist: release.artist, fallbackTitle: release.title), const SizedBox(height: 7), Text(release.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w800)), Text(release.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text2, fontSize: 11.5))]))); }));
  }

  Widget _smallAction(KodaPalette p, {required IconData icon, required String label, required VoidCallback onTap, bool compact = false}) {
    return KodaTapScale(onTap: onTap, child: Container(padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 11, vertical: compact ? 7 : 9), decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: compact ? 14 : 16, color: p.text2), const SizedBox(width: 6), Text(label, style: TextStyle(color: p.text, fontSize: compact ? 11.5 : 12, fontWeight: FontWeight.w700))])));
  }

  Widget _emptyState(KodaPalette p, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Icon(Icons.graphic_eq_rounded, color: p.lime, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: p.text, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: TextStyle(color: p.text2, fontSize: 12.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
