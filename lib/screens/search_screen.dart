import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';

class SearchScreen extends StatefulWidget {
  final KodaAppState appState;
  const SearchScreen({super.key, required this.appState});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;
  bool _searching = false;
  KodaSearchResult? _result;
  int _seq = 0;

  static const List<String> _popular = [
    'madk1d', 'Скриптонит', 'ANIKV', 'SALUKI',
    'Kai Angel', 'Овсянкин', 'The Weeknd', 'Travis Scott',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String val) {
    _debounce?.cancel();
    final q = val.trim();
    if (q.isEmpty) {
      setState(() {
        _searching = false;
        _result = null;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    final mySeq = ++_seq;
    final res = await widget.appState.api.smartSearch(q);
    if (!mounted || mySeq != _seq) return;
    setState(() {
      _searching = false;
      _result = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Text('Поиск', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: KodaColors.surface2,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KodaColors.border),
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.search, size: 18, color: KodaColors.text2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(fontSize: 15, color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Треки, артисты (RU / EN)...',
                        hintStyle: TextStyle(color: KodaColors.text3),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_ctrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _ctrl.clear();
                        _onQueryChanged('');
                      },
                      child: const Icon(CupertinoIcons.clear_circled_solid, size: 18, color: KodaColors.text2),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (_searching)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
            ),
          )
        else if (res == null) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('Популярное', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: KodaColors.text2)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _popular.map((q) {
                  return GestureDetector(
                    onTap: () {
                      _ctrl.text = q;
                      _onQueryChanged(q);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: KodaColors.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: KodaColors.border),
                      ),
                      child: Text(q, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ] else ...[
          if (res.altQuery.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: KodaColors.text2),
                    children: [
                      const TextSpan(text: 'Умный поиск: учтено '),
                      TextSpan(
                        text: res.altQuery,
                        style: const TextStyle(color: KodaColors.lime, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (res.artists.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Text('Артисты', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: res.artists.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final a = res.artists[idx];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArtistScreen(
                              artistName: a.name,
                              initialPicture: a.picture,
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
                                width: 76,
                                height: 76,
                                color: KodaColors.surface2,
                                child: a.picture.startsWith('http')
                                    ? CachedNetworkImage(imageUrl: a.picture, fit: BoxFit.cover, memCacheWidth: 200)
                                    : const Icon(CupertinoIcons.person_fill, color: KodaColors.text3, size: 30),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              a.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          if (res.tracks.isEmpty && res.artists.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 56),
                child: Center(
                  child: Text('Ничего не найдено', style: TextStyle(fontSize: 16, color: KodaColors.text2)),
                ),
              ),
            )
          else if (res.tracks.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text('Треки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 175),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => KodaTrackTile(
                    track: res.tracks[idx],
                    appState: widget.appState,
                    onTap: () => widget.appState.playTracks(res.tracks, idx, contextLabel: 'Поиск'),
                  ),
                  childCount: res.tracks.length,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
