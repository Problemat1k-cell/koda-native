import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/core/theme.dart';
import 'package:koda_native/widgets/signal_art.dart';

void main() {
  for (final width in [320.0, 390.0, 768.0]) {
    testWidgets('KODA Signal fits $width logical pixels', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(theme: buildKodaTheme(KodaPalette.dark),
        home: const Scaffold(body: Padding(padding: EdgeInsets.all(18), child: KodaSignalArt(mood: 'night')))));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(KodaSignalArt)).width, width - 36);
    });
  }
}
