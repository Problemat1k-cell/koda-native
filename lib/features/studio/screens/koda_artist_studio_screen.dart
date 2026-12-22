import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

class KodaArtistStudioScreen extends StatefulWidget {
  final KodaStore store;
  const KodaArtistStudioScreen({super.key, required this.store});

  @override
  State<KodaArtistStudioScreen> createState() => _KodaArtistStudioScreenState();
}

class _KodaArtistStudioScreenState extends State<KodaArtistStudioScreen> {
  final _stageCtrl = TextEditingController();
  final _genreCtrl = TextEditingController(text: 'Хип-хоп');
  final _linkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  final _titleCtrl = TextEditingController();
  final _artistCtrl = TextEditingController();
  final _featCtrl = TextEditingController();
  final _trackGenreCtrl = TextEditingController(text: 'Хип-хоп');
  final _audioUrlCtrl = TextEditingController();
  String _coverUrl = '';

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final av = widget.store.artistVerification;
    _stageCtrl.text = av.stageName.isNotEmpty ? av.stageName : (widget.store.profile?.displayName ?? '');
    _artistCtrl.text = _stageCtrl.text;
    if (av.genre.isNotEmpty) {
      _genreCtrl.text = av.genre;
      _trackGenreCtrl.text = av.genre;
    }
    _linkCtrl.text = av.socialLink;
  }

  @override
  void dispose() {
    _stageCtrl.dispose();
    _genreCtrl.dispose();
    _linkCtrl.dispose();
    _noteCtrl.dispose();
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _featCtrl.dispose();
    _trackGenreCtrl.dispose();
    _audioUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitVerification() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.store.applyArtistVerification(
      stageName: _stageCtrl.text,
      genre: _genreCtrl.text,
      socialLink: _linkCtrl.text,
      proofNote: _noteCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.error;
    });
  }

  Future<void> _pickCover() async {
    try {
      final xf = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, maxHeight: 600, imageQuality: 80);
      if (xf != null && mounted) {
        final bytes = await xf.readAsBytes();
        setState(() => _coverUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}');
      }
    } catch (_) {
      widget.store.showToast('Не удалось открыть галерею');
    }
  }

  Future<void> _submitTrack() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.store.submitArtistTrack(
      title: _titleCtrl.text,
      artist: _artistCtrl.text,
      feat: _featCtrl.text,
      genre: _trackGenreCtrl.text,
      audioUrl: _audioUrlCtrl.text,
      coverUrl: _coverUrl,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.error;
    });
    if (res.ok) {
      _titleCtrl.clear();
      _featCtrl.clear();
      _audioUrlCtrl.clear();
      setState(() => _coverUrl = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final av = store.artistVerification;
        final canUpload = av.isApproved || store.isAdmin;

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
            title: Text('KODA для артистов', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
            children: [
              // Status Banner
              KodaCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: canUpload ? p.liveAccent.withValues(alpha: 0.14) : p.surface2,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(
                        child: KodaVectorIcon(
                          canUpload ? KodaIcon.check : KodaIcon.mic,
                          size: 20,
                          color: canUpload ? p.liveAccent : p.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            canUpload
                                ? 'Статус артиста подтверждён'
                                : (av.isPending ? 'Заявка на рассмотрении' : 'Верификация артиста'),
                            style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            canUpload
                                ? 'Вы можете публиковать свои релизы в каталоге KODA'
                                : (av.status == 'rejected' && av.rejectReason.isNotEmpty
                                    ? 'Отклонено: ${av.rejectReason}'
                                    : 'Подайте заявку, чтобы загружать свои треки'),
                            style: KodaType.caption(p.text2, size: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (!canUpload)
                KodaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Подать заявку', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      _field(p, _stageCtrl, 'Сценическое имя'),
                      const SizedBox(height: 10),
                      _field(p, _genreCtrl, 'Основной жанр'),
                      const SizedBox(height: 10),
                      _field(p, _linkCtrl, 'Ссылка на Telegram-канал / соцсеть / карточку'),
                      const SizedBox(height: 10),
                      _field(p, _noteCtrl, 'Комментарий (необязательно)', maxLines: 2),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!, style: KodaType.caption(p.danger, size: 12.5)),
                      ],
                      const SizedBox(height: 14),
                      _cta(p, 'Отправить заявку', _busy ? null : _submitVerification),
                    ],
                  ),
                )
              else ...[
                KodaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Загрузить релиз', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _pickCover,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 68,
                                height: 68,
                                color: p.surface2,
                                child: _coverUrl.isNotEmpty
                                    ? KodaSmartImage(source: _coverUrl, fit: BoxFit.cover, memCacheWidth: 200)
                                    : Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 24, color: p.text3)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Обложка релиза', style: KodaType.title(p.text, size: 14.5)),
                                const SizedBox(height: 6),
                                KodaPill(
                                  label: _coverUrl.isEmpty ? 'Выбрать из галереи' : 'Заменить обложку',
                                  height: 32,
                                  onTap: _pickCover,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _field(p, _titleCtrl, 'Название трека'),
                      const SizedBox(height: 10),
                      _field(p, _artistCtrl, 'Исполнитель'),
                      const SizedBox(height: 10),
                      _field(p, _featCtrl, 'Фит (необязательно)'),
                      const SizedBox(height: 10),
                      _field(p, _trackGenreCtrl, 'Жанр'),
                      const SizedBox(height: 10),
                      _field(p, _audioUrlCtrl, 'Прямая ссылка на аудио (.mp3 / .m4a)'),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!, style: KodaType.caption(p.danger, size: 12.5)),
                      ],
                      const SizedBox(height: 14),
                      _cta(p, 'Опубликовать трек', _busy ? null : _submitTrack),
                    ],
                  ),
                ),

                if (store.myReleases.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  KodaSectionHeader(title: 'Мои релизы · ${store.myReleases.length}'),
                  const SizedBox(height: 10),
                  ...store.myReleases.map((r) {
                    final stLabel = r.status == 'approved'
                        ? 'Опубликован'
                        : (r.status == 'rejected' ? 'Отклонён' : 'На модерации');
                    final stCol = r.status == 'approved'
                        ? p.liveAccent
                        : (r.status == 'rejected' ? p.danger : p.text2);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: KodaCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            KodaCoverArt(url: r.coverUrl, size: 46, radius: 10),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                  Text('${r.artist} · $stLabel', style: KodaType.caption(stCol, size: 12)),
                                ],
                              ),
                            ),
                            KodaTapScale(
                              scale: 0.86,
                              onTap: () => store.deleteMyArtistTrack(r.id),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: KodaVectorIcon(KodaIcon.trash, size: 18, color: p.danger),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _field(KodaPalette p, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: KodaType.body(p.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: KodaType.body(p.text3),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _cta(KodaPalette p, String label, VoidCallback? onTap) {
    return KodaTapScale(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null ? p.surface3 : p.accent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: _busy
            ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
            : Text(label, style: KodaType.title(onTap == null ? p.text3 : p.onAccent, size: 14.5, weight: FontWeight.w700)),
      ),
    );
  }
}
