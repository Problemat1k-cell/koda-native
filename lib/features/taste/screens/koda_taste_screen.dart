import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_provider_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

class KodaTasteScreen extends StatelessWidget {
  final KodaStore store;
  const KodaTasteScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final shades = store.tasteShades;
        final disliked = store.dislikedTracks;
        final activeSource = store.waveConfig.source;

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.bg,
            foregroundColor: p.text,
            leading: KodaTapScale(
              scale: 0.86,
              onTap: () => Navigator.of(context).pop(),
              child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 22, color: p.text)),
            ),
            title: Text('Вкус и волна', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
            children: [
              // 1. Multi-Provider Engine Source Picker
              Text('Движок рекомендаций', style: KodaType.section(p.text)),
              const SizedBox(height: 6),
              Text(
                'Выберите, откуда бесконечная Волна 3.0 подбирает треки и открытия.',
                style: KodaType.caption(p.text2, size: 12.5),
              ),
              const SizedBox(height: 12),
              ...KodaWaveSource.values.map((src) {
                final on = activeSource == src;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KodaCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    onTap: () => store.setWaveSource(src),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: on ? p.lime.withValues(alpha: 0.16) : p.surface2,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: KodaProviderIcon(
                              src == KodaWaveSource.hybrid ? 'auto' : src.id,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(src.label, style: KodaType.title(p.text, size: 14.5)),
                              Text(src.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                            ],
                          ),
                        ),
                        if (on) KodaVectorIcon(KodaIcon.check, size: 18, color: p.lime),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 22),

              // 2. Taste Shades (Percentage Artist Clusters + 4-Way Weighting!)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Оттенки вкуса', style: KodaType.section(p.text)),
                  Text('${shades.length}', style: KodaType.monoStyle(p.text3, size: 12)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Регулируйте частоту каждого направления — волна перестраивается сразу.',
                style: KodaType.caption(p.text2, size: 12.5),
              ),
              const SizedBox(height: 12),

              if (shades.isEmpty)
                KodaCard(
                  child: Text(
                    'Послушайте или лайкните несколько треков — здесь появятся ваши оттенки вкуса в процентах.',
                    style: KodaType.body(p.text2, size: 13.5),
                  ),
                )
              else
                ...shades.map((sh) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: KodaCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  color: p.surface2,
                                  child: sh.sampleCover.startsWith('http')
                                      ? CachedNetworkImage(imageUrl: kodaResolveImageUrl(sh.sampleCover), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 120)
                                      : Center(child: KodaVectorIcon(KodaIcon.wave, size: 19, color: p.lime)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(sh.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                                    const SizedBox(height: 2),
                                    Text(
                                      sh.vibeLabel.isNotEmpty
                                          ? '${sh.vibeLabel} · ${sh.artists.take(3).join(', ')}'
                                          : sh.artists.join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: KodaType.caption(p.text2, size: 12),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: p.surface2,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text('${sh.percent}%', style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // 4-way tactile weight bar: Чаще | Средне | Реже | Нет
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: p.surface2,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: KodaTasteWeight.values.map((w) {
                                final active = sh.weight == w;
                                final isNever = w == KodaTasteWeight.never;
                                return Expanded(
                                  child: KodaTapScale(
                                    scale: 0.94,
                                    onTap: () => store.setTasteShadeWeight(sh.id, w),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 150),
                                      height: 32,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: active
                                            ? (isNever ? p.danger.withValues(alpha: 0.20) : p.accent)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Text(
                                            w.label,
                                            maxLines: 1,
                                            softWrap: false,
                                            style: TextStyle(
                                              fontFamily: KodaType.display,
                                              fontSize: 12,
                                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                              color: active
                                                  ? (isNever ? p.danger : p.onAccent)
                                                  : p.text2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 22),

              // 3. Disliked Tracks Manager («Не нравится»)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Не нравится', style: KodaType.section(p.text)),
                  Text('${disliked.length}', style: KodaType.monoStyle(p.text3, size: 12)),
                ],
              ),
              const SizedBox(height: 10),
              if (disliked.isEmpty)
                KodaCard(
                  child: Text(
                    'Здесь появятся треки, которые вы отметили как «Не интересно». В любой момент их можно вернуть обратно в волну.',
                    style: KodaType.body(p.text2, size: 13.5),
                  ),
                )
              else
                KodaCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Column(
                    children: List.generate(disliked.length, (i) {
                      final t = disliked[i];
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                KodaVectorIcon(KodaIcon.dislike, size: 18, color: p.danger),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                      Text(t.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                                    ],
                                  ),
                                ),
                                KodaPill(
                                  label: 'Вернуть',
                                  height: 30,
                                  onTap: () => store.restoreDislikedTrack(t.trackKey),
                                ),
                              ],
                            ),
                          ),
                          if (i < disliked.length - 1) Divider(height: 1, color: p.border),
                        ],
                      );
                    }),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
