import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/services/koda_secure_storage.dart';

class KodaPhotoViewerScreen extends StatefulWidget {
  final String imageSource;
  final String senderName;
  final String timeLabel;
  final String heroTag;

  const KodaPhotoViewerScreen({
    super.key,
    required this.imageSource,
    this.senderName = '',
    this.timeLabel = '',
    required this.heroTag,
  });

  static void open(
    BuildContext context, {
    required String imageSource,
    String senderName = '',
    String timeLabel = '',
    required String heroTag,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, __, ___) => KodaPhotoViewerScreen(
          imageSource: imageSource,
          senderName: senderName,
          timeLabel: timeLabel,
          heroTag: heroTag,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  State<KodaPhotoViewerScreen> createState() => _KodaPhotoViewerScreenState();
}

class _KodaPhotoViewerScreenState extends State<KodaPhotoViewerScreen> {
  final TransformationController _txCtrl = TransformationController();
  double _dragDy = 0.0;

  @override
  void dispose() {
    _txCtrl.dispose();
    super.dispose();
  }

  void _toggleDoubleTapZoom() {
    final currentScale = _txCtrl.value.getMaxScaleOnAxis();
    if (currentScale > 1.2) {
      _txCtrl.value = Matrix4.identity();
    } else {
      _txCtrl.value = Matrix4.diagonal3Values(2.4, 2.4, 1.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bgOpacity = (1.0 - (_dragDy.abs() / 320.0)).clamp(0.35, 1.0).toDouble();

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: bgOpacity),
      body: GestureDetector(
        onVerticalDragUpdate: (d) {
          if (_txCtrl.value.getMaxScaleOnAxis() <= 1.05) {
            setState(() => _dragDy += d.delta.dy);
          }
        },
        onVerticalDragEnd: (_) {
          if (_dragDy.abs() > 110) {
            Navigator.of(context).pop();
          } else {
            setState(() => _dragDy = 0.0);
          }
        },
        onDoubleTap: _toggleDoubleTapZoom,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(0, _dragDy),
              child: InteractiveViewer(
                transformationController: _txCtrl,
                minScale: 1.0,
                maxScale: 4.5,
                child: Center(
                  child: Hero(
                    tag: widget.heroTag,
                    child: KodaSmartImage(source: widget.imageSource, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: 0.78), Colors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    KodaTapScale(
                      scale: 0.88,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), shape: BoxShape.circle),
                        child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 17, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.senderName.isNotEmpty)
                            Text(widget.senderName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 15, weight: FontWeight.w700)),
                          if (widget.timeLabel.isNotEmpty)
                            Text(widget.timeLabel, style: KodaType.monoStyle(Colors.white60, size: 11)),
                        ],
                      ),
                    ),
                    if (widget.imageSource.startsWith('http'))
                      KodaTapScale(
                        scale: 0.88,
                        onTap: () => KodaSecureStorage.shareText(widget.imageSource, subject: 'Фото из KODA'),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), shape: BoxShape.circle),
                          child: const Center(child: KodaVectorIcon(KodaIcon.share, size: 16, color: Colors.white)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
