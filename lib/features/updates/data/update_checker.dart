import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

/// A newer release found on GitHub.
class AppUpdate {
  const AppUpdate({required this.version, required this.downloadUrl});

  /// Latest release version without the leading "v", e.g. "1.1.0".
  final String version;

  /// Direct APK download URL from the GitHub release assets.
  final String downloadUrl;
}

/// Checks the latest GitHub release of the app repository and reports
/// an [AppUpdate] when it is newer than the installed version.
///
/// The repository is public, so no token is needed (and none must ever
/// be embedded in the APK). Any failure — offline, rate limit, bad
/// response — simply means "no update shown"; it never blocks the app.
class UpdateChecker {
  const UpdateChecker({http.Client? client}) : _client = client;

  final http.Client? _client;

  static const _latestReleaseUrl =
      'https://api.github.com/repos/salah-rafat80/simple-auth-app/releases/latest';

  Future<AppUpdate?> checkForUpdate() async {
    try {
      final client = _client ?? http.Client();
      final response = await client
          .get(
            Uri.parse(_latestReleaseUrl),
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final tag = (json['tag_name'] as String? ?? '').trim();
      final latest = tag.startsWith('v') ? tag.substring(1) : tag;
      if (latest.isEmpty) return null;

      final assets = json['assets'] as List<dynamic>? ?? const [];
      String? apkUrl;
      for (final asset in assets) {
        final map = asset as Map<String, dynamic>;
        final name = map['name'] as String? ?? '';
        if (name.endsWith('.apk')) {
          apkUrl = map['browser_download_url'] as String?;
          break;
        }
      }
      if (apkUrl == null || apkUrl.isEmpty) return null;

      final installed = (await PackageInfo.fromPlatform()).version;
      if (!isNewerVersion(latest, installed)) return null;

      return AppUpdate(version: latest, downloadUrl: apkUrl);
    } catch (_) {
      return null;
    }
  }

  /// True when [latest] is a higher semantic version than [installed].
  static bool isNewerVersion(String latest, String installed) {
    List<int> parse(String v) => v
        .split('+')
        .first
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList();
    final a = parse(latest);
    final b = parse(installed);
    final length = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }
}
