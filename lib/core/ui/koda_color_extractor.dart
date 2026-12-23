import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'koda_artwork.dart';

/// Fast zero-dependency dominant accent color extractor using dart:ui codec (24x24 downsample).
/// Caches results by URL so switching back to a track is instantaneous (0ms).
class KodaColorExtractor {
  static final Map<String, Color> _cache = {};
  static final Map<String, Future<Color?>> _inFlight = {};

  static Color? peek(String url) => _cache[url];

  static Future<Color?> extract(String url) {
    if (!url.startsWith('http')) return Future.value(null);
    final hit = _cache[url];
    if (hit != null) return Future.value(hit);
    final pending = _inFlight[url];
    if (pending != null) return pending;

    final fut = _compute(url).then((c) {
      _inFlight.remove(url);
      if (c != null) {
        if (_cache.length > 120) _cache.clear();
        _cache[url] = c;
      }
      return c;
    });
    _inFlight[url] = fut;
    return fut;
  }

  static Future<Color?> _compute(String url) async {
    try {
      final smallUrl = optimizeArtworkUrl(url, 64);
      final resp = await http.get(Uri.parse(smallUrl), headers: kKodaImageHeaders)
          .timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) return null;

      final codec = await ui.instantiateImageCodec(
        resp.bodyBytes,
        targetWidth: 24,
        targetHeight: 24,
      );
      final frame = await codec.getNextFrame();
      final bd = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
      frame.image.dispose();
      codec.dispose();
      if (bd == null) return null;

      final bytes = bd.buffer.asUint8List();
      // 18 hue bins (20 deg each) weighted by saturation & mid-brightness
      final binWeights = List<double>.filled(18, 0.0);
      final binR = List<double>.filled(18, 0.0);
      final binG = List<double>.filled(18, 0.0);
      final binB = List<double>.filled(18, 0.0);
      double totalR = 0, totalG = 0, totalB = 0, totalCnt = 0;

      for (int i = 0; i + 3 < bytes.length; i += 4) {
        final a = bytes[i + 3];
        if (a < 180) continue;
        final r = bytes[i];
        final g = bytes[i + 1];
        final b = bytes[i + 2];
        totalR += r;
        totalG += g;
        totalB += b;
        totalCnt += 1;

        final hsv = HSVColor.fromColor(Color.fromARGB(255, r, g, b));
        if (hsv.value < 0.14 || hsv.value > 0.96) continue;
        if (hsv.saturation < 0.18) continue;

        final bin = (hsv.hue / 20.0).floor().clamp(0, 17);
        final w = (hsv.saturation * hsv.saturation) * (0.4 + 0.6 * hsv.value);
        binWeights[bin] += w;
        binR[bin] += r * w;
        binG[bin] += g * w;
        binB[bin] += b * w;
      }

      int bestBin = -1;
      double bestW = 0.0;
      for (int i = 0; i < 18; i++) {
        if (binWeights[i] > bestW) {
          bestW = binWeights[i];
          bestBin = i;
        }
      }

      Color picked;
      if (bestBin >= 0 && bestW > 1.2) {
        final r = (binR[bestBin] / bestW).round().clamp(0, 255);
        final g = (binG[bestBin] / bestW).round().clamp(0, 255);
        final b = (binB[bestBin] / bestW).round().clamp(0, 255);
        picked = Color.fromARGB(255, r, g, b);
      } else if (totalCnt > 0) {
        picked = Color.fromARGB(
          255,
          (totalR / totalCnt).round().clamp(0, 255),
          (totalG / totalCnt).round().clamp(0, 255),
          (totalB / totalCnt).round().clamp(0, 255),
        );
      } else {
        return null;
      }

      // Normalize saturation & luminance so UI accents are vivid and never muddy
      final hsv = HSVColor.fromColor(picked);
      if (hsv.saturation < 0.12) {
        // Monochrome cover -> cool silver-slate tint
        return const Color(0xFF8A93A6);
      }
      return hsv
          .withSaturation(hsv.saturation.clamp(0.42, 0.85))
          .withValue(hsv.value.clamp(0.58, 0.90))
          .toColor();
    } catch (_) {
      return null;
    }
  }
}
