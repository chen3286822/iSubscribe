import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Fetches and disk-caches product logos/favicons for global and Chinese services.
/// Automatically skips network work in `flutter test` environments so widget tests stay deterministic.
class BrandIconCache {
  BrandIconCache._();
  static final BrandIconCache instance = BrandIconCache._();

  final Map<String, Uint8List> _memory = {};
  final Map<String, DateTime> _failedAt = {};
  final Map<String, Future<Uint8List?>> _inflight = {};
  final Map<String, Set<VoidCallback>> _listeners = {};
  String? _cacheDirPath;

  static const Duration _failureCooldown = Duration(seconds: 60);

  static bool get _isTestEnv =>
      Platform.environment.containsKey('FLUTTER_TEST');

  /// Extracts a clean hostname (e.g. `bilibili.com` or `vip.wps.cn`) from a URL or domain string.
  static String? extractDomain(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    final normalized =
        trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
      return null;
    }
    return uri.host.toLowerCase();
  }

  /// Extracts the target host when [url] is an auto-generated favicon proxy URL
  /// (`favicon.im/<host>` or `www.google.com/s2/favicons?domain=<host>`).
  static String? extractManagedFaviconDomain(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host == 'favicon.im') {
      final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
      return extractDomain(seg);
    }
    if (host == 'www.google.com' && uri.path == '/s2/favicons') {
      return extractDomain(uri.queryParameters['domain']);
    }
    return null;
  }

  /// Resolves the canonical cache key shared by presets and subscription items.
  static String? canonicalCacheKey({
    String? iconUrl,
    String? serviceUrl,
  }) {
    final domain = extractDomain(serviceUrl);
    final explicit =
        (iconUrl != null && iconUrl.trim().isNotEmpty) ? iconUrl.trim() : null;
    if (explicit == null) return domain;
    final managedDomain = extractManagedFaviconDomain(explicit);
    if (managedDomain != null) {
      return domain ?? managedDomain;
    }
    return explicit;
  }

  /// Suggests a best-effort favicon URL for storing in `iconUrl` when creating/updating a subscription.
  static String? defaultIconUrlForServiceUrl(String? serviceUrl) {
    final domain = extractDomain(serviceUrl);
    if (domain == null) return null;
    return 'https://favicon.im/$domain?larger=true';
  }

  /// Synchronously returns already-cached bytes for [iconUrl] / [serviceUrl] if present in memory.
  Uint8List? peekCached({
    String? iconUrl,
    String? serviceUrl,
  }) {
    final key = canonicalCacheKey(iconUrl: iconUrl, serviceUrl: serviceUrl);
    if (key == null) return null;
    return _memory[key];
  }

  void addKeyListener(String key, VoidCallback listener) {
    _listeners.putIfAbsent(key, () => <VoidCallback>{}).add(listener);
  }

  void removeKeyListener(String key, VoidCallback listener) {
    final set = _listeners[key];
    if (set == null) return;
    set.remove(listener);
    if (set.isEmpty) {
      _listeners.remove(key);
    }
  }

  void _notifyKeyListeners(String key) {
    final set = _listeners[key];
    if (set == null || set.isEmpty) return;
    for (final cb in List<VoidCallback>.from(set)) {
      cb();
    }
  }

  @visibleForTesting
  void resetForTest() {
    _memory.clear();
    _failedAt.clear();
    _inflight.clear();
    _listeners.clear();
  }

  @visibleForTesting
  void putMemoryForTest(String key, Uint8List bytes) {
    _memory[key] = bytes;
    _failedAt.remove(key);
    _notifyKeyListeners(key);
  }

  Future<Uint8List?> resolveIcon({
    String? iconUrl,
    String? serviceUrl,
    bool forceRefresh = false,
  }) {
    if (_isTestEnv) return Future.value(null);

    final domain = extractDomain(serviceUrl);
    final explicit =
        (iconUrl != null && iconUrl.trim().isNotEmpty) ? iconUrl.trim() : null;
    final cacheKey = canonicalCacheKey(iconUrl: explicit, serviceUrl: serviceUrl);
    if (cacheKey == null) return Future.value(null);

    if (!forceRefresh) {
      final cached = _memory[cacheKey];
      if (cached != null) {
        return Future.value(cached);
      }
      final failedAt = _failedAt[cacheKey];
      if (failedAt != null &&
          DateTime.now().difference(failedAt) < _failureCooldown) {
        return Future.value(null);
      }
      if (_inflight.containsKey(cacheKey)) {
        return _inflight[cacheKey]!;
      }
    }

    final managedDomain = extractManagedFaviconDomain(explicit);
    final effectiveDomain = domain ?? managedDomain;
    final explicitCandidate = managedDomain != null ? null : explicit;

    final future = _fetchOrLoad(
      cacheKey: cacheKey,
      explicitUrl: explicitCandidate,
      domain: effectiveDomain,
      forceRefresh: forceRefresh,
    );
    _inflight[cacheKey] = future;
    future.whenComplete(() => _inflight.remove(cacheKey));
    return future;
  }

  Future<Uint8List?> _fetchOrLoad({
    required String cacheKey,
    String? explicitUrl,
    String? domain,
    required bool forceRefresh,
  }) async {
    final cacheFile = await _cacheFileFor(cacheKey);
    if (!forceRefresh && cacheFile != null && await cacheFile.exists()) {
      try {
        final bytes = await cacheFile.readAsBytes();
        if (_isValidImageBytes(bytes)) {
          _memory[cacheKey] = bytes;
          _failedAt.remove(cacheKey);
          _notifyKeyListeners(cacheKey);
          return bytes;
        }
      } catch (_) {}
    }

    final candidates = <String>[
      ?explicitUrl,
      if (domain != null) ...[
        'https://favicon.im/$domain?larger=true',
        'https://$domain/apple-touch-icon.png',
        'https://www.google.com/s2/favicons?domain=$domain&sz=128',
        'https://$domain/favicon.ico',
      ],
    ];

    final seen = <String>{};
    for (final url in candidates) {
      if (!seen.add(url)) continue;
      final bytes = await _tryDownload(url);
      if (bytes != null) {
        _memory[cacheKey] = bytes;
        _failedAt.remove(cacheKey);
        if (cacheFile != null) {
          try {
            await cacheFile.writeAsBytes(bytes, flush: true);
          } catch (_) {}
        }
        _notifyKeyListeners(cacheKey);
        return bytes;
      }
    }

    _failedAt[cacheKey] = DateTime.now();
    return null;
  }

  Future<Uint8List?> _tryDownload(String url) async {
    try {
      final res = await http
          .get(
            Uri.parse(url),
            headers: const {
              'User-Agent': 'iSubscribe/1.0 (+https://github.com/chen3286822/iSubscribe)',
            },
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200 && _isValidImageBytes(res.bodyBytes)) {
        return res.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  Future<File?> _cacheFileFor(String key) async {
    try {
      _cacheDirPath ??=
          p.join((await getApplicationSupportDirectory()).path, 'icon_cache');
      final dir = Directory(_cacheDirPath!);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final safeName = key
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      final hash = key.hashCode.toUnsigned(32).toRadixString(16);
      final trimmed =
          safeName.length > 48 ? safeName.substring(0, 48) : safeName;
      return File(p.join(dir.path, '${trimmed}_$hash.img'));
    } catch (_) {
      return null;
    }
  }

  static bool _isValidImageBytes(Uint8List bytes) {
    if (bytes.length < 32) return false;
    // PNG
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    // JPEG
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    // GIF
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) {
      return true;
    }
    // WebP (RIFF....WEBP)
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    // ICO (00 00 01 00)
    if (bytes[0] == 0x00 &&
        bytes[1] == 0x00 &&
        bytes[2] == 0x01 &&
        bytes[3] == 0x00) {
      return true;
    }
    return false;
  }
}
