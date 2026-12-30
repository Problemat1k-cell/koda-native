import 'dart:io';

/// Parsed VLESS connection URI metadata (`vless://uuid@host:port?...#remark`).
class KodaVlessConfig {
  final String rawUri;
  final String uuid;
  final String host;
  final int port;
  final String remark;
  final String security;
  final String sni;

  const KodaVlessConfig({
    required this.rawUri,
    required this.uuid,
    required this.host,
    required this.port,
    required this.remark,
    required this.security,
    required this.sni,
  });

  static KodaVlessConfig? tryParse(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.toLowerCase().startsWith('vless://')) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty || uri.userInfo.isEmpty) return null;
    final port = uri.hasPort ? uri.port : 443;
    String remark = '${uri.host}:$port';
    if (uri.fragment.isNotEmpty) {
      try {
        remark = Uri.decodeComponent(uri.fragment);
      } catch (_) {
        remark = uri.fragment;
      }
    }
    return KodaVlessConfig(
      rawUri: trimmed,
      uuid: uri.userInfo,
      host: uri.host,
      port: port,
      remark: remark,
      security: (uri.queryParameters['security'] ?? 'reality').toLowerCase(),
      sni: uri.queryParameters['sni'] ?? uri.host,
    );
  }
}

class _KodaHttpProxyOverrides extends HttpOverrides {
  final String proxySpec;
  _KodaHttpProxyOverrides(this.proxySpec);

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    if (proxySpec.isNotEmpty) {
      client.findProxy = (_) => 'PROXY $proxySpec; DIRECT';
    }
    return client;
  }
}

/// Centralized KODA v6.3 Zero-VPN Gateway, Local Proxy & VLESS Helper.
/// Routes Vercel API, SoundCloud, Deezer, LRCLIB, iTunes, YouTube/Piped & blocked cover hosts
/// through KODA's high-speed Caddy gateway (or a user's custom domain) so KODA works in Russia
/// without VPN and streams cached tracks directly from Caddy with minimal latency.
class KodaGateway {
  static const String defaultGateway = 'https://104-143-215-130.sslip.io';
  static const String directVercelBase = 'https://koda-app-otv7.vercel.app';
  static const String clientHeaderName = 'X-Koda-Client';
  static const String clientHeaderValue = 'koda-native-v5';
  static const Map<String, String> clientHeaders = {
    clientHeaderName: clientHeaderValue,
  };

  static String _proxyMode = 'builtin'; // 'builtin' | 'custom' | 'off'
  static String _customGateway = '';
  static String _localHttpProxy = '';
  static bool _proxyCovers = true;
  static bool _bootFallbackDirect = false;

  /// Security validation: custom gateways MUST use HTTPS and must NOT target localhost / private metadata IPs.
  static bool isSafeHttpsOrigin(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host == '0.0.0.0' ||
        host.endsWith('.local') ||
        host.startsWith('169.254.') ||
        host.startsWith('10.') ||
        host.startsWith('192.168.') ||
        RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(host)) {
      return false;
    }
    return true;
  }

  /// Security helper for user-provided external links (prevents koda://, javascript:, file:, tel:, data: injection).
  static Uri? safeExternalUri(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) return null;
    final schemeMatch = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*):').firstMatch(trimmed);
    if (schemeMatch != null) {
      final sch = schemeMatch.group(1)!.toLowerCase();
      if (sch != 'https' && sch != 'http') return null;
    }
    final normalized = schemeMatch != null ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return null;
    final sch = uri.scheme.toLowerCase();
    if ((sch != 'https' && sch != 'http') || uri.host.isEmpty || !uri.host.contains('.')) return null;
    return uri;
  }

  static void configure({
    required String mode,
    required String customUrl,
    required bool proxyCovers,
    String localHttpProxy = '',
  }) {
    _proxyMode = mode.trim().toLowerCase();
    var clean = customUrl.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    _customGateway = isSafeHttpsOrigin(clean) ? clean : '';
    _proxyCovers = proxyCovers;
    _bootFallbackDirect = false;

    final cleanLocal = localHttpProxy.trim().replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    _localHttpProxy = RegExp(r'^[a-zA-Z0-9.-]+:\d{2,5}$').hasMatch(cleanLocal) ? cleanLocal : '';
    HttpOverrides.global = _localHttpProxy.isNotEmpty ? _KodaHttpProxyOverrides(_localHttpProxy) : null;
  }

  /// Safety net: if VPS Caddyfile doesn't yet have /koda-health (HTTP 404),
  /// temporarily fall back to direct mode for this session so the app never breaks.
  static void setBootFallbackDirect(bool fallback) {
    _bootFallbackDirect = fallback;
  }

  static bool get isBootFallbackDirect => _bootFallbackDirect;
  static String get proxyMode => _proxyMode;
  static bool get proxyCovers => _proxyCovers;

  /// Configured gateway origin ignoring temporary boot fallback (used by health checks).
  static String? get configuredGateway {
    if (_proxyMode == 'off') return null;
    if (_proxyMode == 'custom') {
      if (isSafeHttpsOrigin(_customGateway)) {
        return _customGateway;
      }
      return defaultGateway;
    }
    return defaultGateway;
  }

  /// Active HTTPS gateway origin (without trailing slash), or `null` when Direct mode is active.
  static String? get activeGateway {
    if (_bootFallbackDirect) return null;
    if (_proxyMode == 'off') return null;
    if (_proxyMode == 'custom') {
      if (isSafeHttpsOrigin(_customGateway)) {
        return _customGateway;
      }
      return defaultGateway;
    }
    return defaultGateway;
  }

  static bool get useGateway => activeGateway != null;

  static String get kodaApiBase => activeGateway != null ? '${activeGateway!}/koda-api' : directVercelBase;
  static String get soundcloudApiBase => activeGateway != null ? '${activeGateway!}/sc-api' : 'https://api-v2.soundcloud.com';
  static String get soundcloudWebBase => activeGateway != null ? '${activeGateway!}/sc-web' : 'https://soundcloud.com';
  static String get soundcloudCdnBase => activeGateway != null ? '${activeGateway!}/sc-cdn' : 'https://a-v2.sndcdn.com';
  static String get deezerApiBase => activeGateway != null ? '${activeGateway!}/dz-api' : 'https://api.deezer.com';
  static String get lrclibBase => activeGateway != null ? '${activeGateway!}/lrc-api' : 'https://lrclib.net';
  static String get itunesBase => activeGateway != null ? '${activeGateway!}/itunes-api' : 'https://itunes.apple.com';
  static String? get pipedGatewayBase => activeGateway != null ? '${activeGateway!}/piped-api' : null;
  static String get healthUrl => configuredGateway != null ? '${configuredGateway!}/koda-health' : '$directVercelBase/api/stream?ping=1';

  static String rewriteSoundCloudApiUrl(String url) {
    final gw = activeGateway;
    if (gw == null) return url;
    if (url.startsWith('https://api-v2.soundcloud.com/')) {
      return '$gw/sc-api/${url.substring('https://api-v2.soundcloud.com/'.length)}';
    }
    return url;
  }

  static String rewriteSoundCloudAssetUrl(String url) {
    final gw = activeGateway;
    if (gw == null) return url;
    if (url.startsWith('https://a-v2.sndcdn.com/')) {
      return '$gw/sc-cdn/${url.substring('https://a-v2.sndcdn.com/'.length)}';
    }
    return url;
  }

  static String rewriteStreamUrl(String url) {
    final gw = activeGateway;
    if (gw == null) return url;
    if (url.startsWith('$directVercelBase/')) {
      return '$gw/koda-api/${url.substring(directVercelBase.length + 1)}';
    }
    return url;
  }

  /// Rewrites blocked/throttled album artwork hosts (SoundCloud, YouTube, Deezer) through Caddy `/img/*`,
  /// while leaving open/fast hosts (Yandex, Apple Music) direct to save VPS bandwidth!
  static String rewriteCoverUrl(String url) {
    final gw = activeGateway;
    if (!_proxyCovers || gw == null || !url.startsWith('http')) return url;
    const map = <String, String>{
      'https://i1.sndcdn.com/': '/img/sc/',
      'https://i2.sndcdn.com/': '/img/sc2/',
      'https://i3.sndcdn.com/': '/img/sc3/',
      'https://i4.sndcdn.com/': '/img/sc4/',
      'https://a1.sndcdn.com/': '/img/sca/',
      'https://i.ytimg.com/': '/img/yt/',
      'https://lh3.googleusercontent.com/': '/img/gg/',
      'https://e-cdns-images.dzcdn.net/': '/img/dz/',
      'https://cdn-images.dzcdn.net/': '/img/dz2/',
    };
    for (final entry in map.entries) {
      if (url.startsWith(entry.key)) {
        return '$gw${entry.value}${url.substring(entry.key.length)}';
      }
    }
    return url;
  }
}
