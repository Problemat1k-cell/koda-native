import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';

class ArtistStudioScreen extends StatefulWidget {
  final KodaAppState appState;
  const ArtistStudioScreen({super.key, required this.appState});

  @override
  State<ArtistStudioScreen> createState() => _ArtistStudioScreenState();
}

class _ArtistStudioScreenState extends State<ArtistStudioScreen> {
  // Verification form
  final _stageCtrl = TextEditingController();
  final _genreCtrl = TextEditingController(text: 'Хип-хоп');
  final _linkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  // Track upload form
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
    final av = widget.appState.artistVerification;
    _stageCtrl.text = av.stageName.isNotEmpty ? av.stageName : (widget.appState.profile?.displayName ?? '');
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
    final res = await widget.appState.applyArtistVerification(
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
    } catch (_) {}
  }

  Future<void> _submitTrack() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.appState.submitArtistTrack(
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
      animation: widget.appState,
      builder: (context, _) {
        final app = widget.appState;
        final av = app.artistVerification;
        final canUpload = av.isApproved || app.isAdmin;

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.bg,
            foregroundColor: p.text,
            elevation: 0,
            title: Text('KODA для артистов', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 56),
            children: [
              // Status banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: canUpload ? p.lime.withValues(alpha: 0.4) : p.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.lime.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        canUpload ? Icons.verified_rounded : CupertinoIcons.music_mic,
                        color: p.lime,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            canUpload
                                ? 'Статус артиста подтверждён ✓'
                                : (av.isPending ? 'Заявка на рассмотрении' : 'Верификация артиста'),
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: p.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            canUpload
                                ? 'Вы можете публиковать свои релизы в каталоге KODA'
                                : (av.status == 'rejected' && av.rejectReason.isNotEmpty
                                    ? 'Отклонено: ${av.rejectReason}'
                                    : 'Подайте заявку, чтобы загружать свои треки'),
                            style: TextStyle(fontSize: 12.5, color: p.text2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (!canUpload)
                _card(
                  p,
                  'ПОДАТЬ ЗАЯВКУ',
                  Column(
                    children: [
                      _inp(p, _stageCtrl, 'Сценическое имя'),
                      const SizedBox(height: 10),
                      _inp(p, _genreCtrl, 'Основной жанр'),
                      const SizedBox(height: 10),
                      _inp(p, _linkCtrl, 'Ссылка на Telegram-канал / соцсеть / карточку'),
                      const SizedBox(height: 10),
                      _inp(p, _noteCtrl, 'Комментарий (необязательно)', maxLines: 2),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!, style: TextStyle(color: p.danger, fontSize: 12.5)),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: p.text,
                            foregroundColor: p.bg,
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _busy ? null : _submitVerification,
                          child: _busy
                              ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.bg))
                              : const Text('Отправить заявку', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                _card(
                  p,
                  'ЗАГРУЗИТЬ НОВЫЙ РЕЛИЗ',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                    : Icon(CupertinoIcons.photo_fill, color: p.text3, size: 26),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Обложка релиза', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.text)),
                                const SizedBox(height: 4),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: p.borderHi),
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  ),
                                  onPressed: _pickCover,
                                  child: Text(_coverUrl.isEmpty ? 'Выбрать из галереи' : 'Заменить обложку', style: TextStyle(fontSize: 12, color: p.text)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _inp(p, _titleCtrl, 'Название трека'),
                      const SizedBox(height: 10),
                      _inp(p, _artistCtrl, 'Исполнитель'),
                      const SizedBox(height: 10),
                      _inp(p, _featCtrl, 'Фит (необязательно)'),
                      const SizedBox(height: 10),
                      _inp(p, _trackGenreCtrl, 'Жанр'),
                      const SizedBox(height: 10),
                      _inp(p, _audioUrlCtrl, 'Прямая ссылка на аудио (.mp3 / .m4a / Google Drive)'),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!, style: TextStyle(color: p.danger, fontSize: 12.5)),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: p.lime,
                            foregroundColor: Colors.black,
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _busy ? null : _submitTrack,
                          child: _busy
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                              : const Text('Опубликовать трек', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                ),

                if (app.myReleases.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('Мои релизы (${app.myReleases.length})', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                  const SizedBox(height: 10),
                  ...app.myReleases.map((r) {
                    final stLabel = r.status == 'approved'
                        ? 'Опубликован'
                        : (r.status == 'rejected' ? 'Отклонён' : 'На модерации');
                    final stCol = r.status == 'approved' ? p.lime : (r.status == 'rejected' ? p.danger : p.text2);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            TrackCoverArt(url: r.coverUrl, size: 46, radius: 10),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                                  Text('${r.artist} • $stLabel', style: TextStyle(fontSize: 12, color: stCol)),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => app.deleteMyArtistTrack(r.id),
                              icon: Icon(CupertinoIcons.trash, size: 18, color: p.danger),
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

  Widget _card(KodaPalette p, String label, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: p.lime)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _inp(KodaPalette p, TextEditingController c, String hint, {int maxLines = 1}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      style: TextStyle(color: p.text, fontSize: 14.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.text3),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      ),
    );
  }
}
