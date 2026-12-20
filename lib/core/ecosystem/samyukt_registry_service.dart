import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum SamyuktAppStatus {
  production('production', 'Production'),
  published('published', 'Published'),
  comingSoon('coming_soon', 'Coming Soon');

  const SamyuktAppStatus(this.id, this.label);
  final String id;
  final String label;

  bool get isLiveOnStore =>
      this == SamyuktAppStatus.production || this == SamyuktAppStatus.published;

  static SamyuktAppStatus? tryParse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    for (final s in SamyuktAppStatus.values) {
      if (s.id == normalized) return s;
    }
    return null; // Excludes draft, in_progress, closed_testing, or unknown
  }
}

class SamyuktAppEntry {
  const SamyuktAppEntry({
    required this.id,
    required this.appName,
    required this.description,
    required this.status,
    this.iconUrl,
    this.playStoreUrl,
    this.packageName,
  });

  final String id;
  final String appName;
  final String description;
  final SamyuktAppStatus status;
  final String? iconUrl;
  final String? playStoreUrl;
  final String? packageName;
}

class SamyuktRegistryResult {
  const SamyuktRegistryResult({
    required this.apps,
    required this.fromCache,
    this.hasError = false,
  });

  final List<SamyuktAppEntry> apps;
  final bool fromCache;
  final bool hasError;
}

/// Fetches, filters, validates, and locally caches the centralized Samyukt GitHub app registry.
class SamyuktRegistryService {
  SamyuktRegistryService({this._cacheDirOverride});

  static const String registryUrl =
      'https://raw.githubusercontent.com/kachakaran6/Application-json/main/app.json';
  static const String assetBase =
      'https://raw.githubusercontent.com/kachakaran6/Application-json/main/images/';
  static const String _repoRawRoot =
      'https://raw.githubusercontent.com/kachakaran6/Application-json/main';

  final Directory? _cacheDirOverride;

  Future<File> _cacheFile() async {
    final dir = _cacheDirOverride ?? await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File(p.join(dir.path, 'samyukt_apps_cache.json'));
  }

  /// Resolves registry-relative `/images/...` paths or validates HTTPS URLs.
  static String? resolveIconUrl(String? rawIconUrl) {
    if (rawIconUrl == null) return null;
    final trimmed = rawIconUrl.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed)?.hasAuthority == true ? trimmed : null;
    }
    if (trimmed.startsWith('http://')) {
      return null; // Reject insecure HTTP icon URLs
    }
    if (trimmed.startsWith('/images/')) {
      return '$_repoRawRoot$trimmed';
    }
    if (trimmed.startsWith('/')) {
      return '$assetBase${trimmed.substring(1)}';
    }
    return '$assetBase$trimmed';
  }

  /// Validates an external HTTPS Play Store URL.
  static String? validateHttpsUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (!trimmed.startsWith('https://')) return null;
    final uri = Uri.tryParse(trimmed);
    return (uri != null && uri.hasAuthority) ? trimmed : null;
  }

  /// Strictly parses ONLY `apps[]` (never `websites[]`) and ONLY
  /// `production`, `published`, and `coming_soon` statuses.
  static List<SamyuktAppEntry> parseAndFilterApps(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Registry root must be a JSON object.');
    }
    final appsRaw = decoded['apps'];
    if (appsRaw is! List) return const [];

    final entries = <SamyuktAppEntry>[];
    for (final item in appsRaw) {
      if (item is! Map<String, dynamic>) continue;
      final status = SamyuktAppStatus.tryParse(item['status'] as String?);
      if (status == null) continue;

      final name = (item['appName'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;

      final id = (item['id'] as String?)?.trim() ?? name;
      final desc = (item['tagline'] as String?)?.trim().isNotEmpty == true
          ? (item['tagline'] as String).trim()
          : ((item['description'] as String?)?.trim() ?? '');

      entries.add(
        SamyuktAppEntry(
          id: id,
          appName: name,
          description: desc,
          status: status,
          iconUrl: resolveIconUrl(item['iconUrl'] as String?),
          playStoreUrl: validateHttpsUrl(item['playStoreUrl'] as String?),
          packageName: (item['packageName'] as String?)?.trim(),
        ),
      );
    }
    return entries;
  }

  Future<SamyuktRegistryResult> fetchApps({bool forceRefresh = false}) async {
    final cache = await _cacheFile();

    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10);
      try {
        final req = await client.getUrl(Uri.parse(registryUrl));
        final res = await req.close().timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final body = await res.transform(utf8.decoder).join();
          final parsed = parseAndFilterApps(body);
          await cache.writeAsString(body, flush: true);
          return SamyuktRegistryResult(apps: parsed, fromCache: false);
        }
      } finally {
        client.close();
      }
    } catch (_) {
      // Fall back to local cache gracefully when offline or GitHub is unreachable.
    }

    if (await cache.exists()) {
      try {
        final cachedBody = await cache.readAsString();
        final parsed = parseAndFilterApps(cachedBody);
        return SamyuktRegistryResult(apps: parsed, fromCache: true);
      } catch (_) {
        // Corrupt cache handled cleanly below.
      }
    }

    return const SamyuktRegistryResult(
      apps: [],
      fromCache: false,
      hasError: true,
    );
  }
}
