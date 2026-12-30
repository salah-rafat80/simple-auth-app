import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/widgets/gradient_auth_button.dart';
import '../data/update_checker.dart';

/// Shows an "Update available" card when a newer GitHub release
/// exists. The APK downloads INSIDE the app with progress, then the
/// Android system installer opens to replace the old version — no
/// browser, no GitHub page. (Android always asks for one final
/// "Install" tap; silent install is not allowed for normal apps.)
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key, this.checker = const UpdateChecker()});

  final UpdateChecker checker;

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  AppUpdate? _update;
  bool _downloading = false;
  double _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.checker.checkForUpdate().then((update) {
      if (mounted && update != null) {
        setState(() => _update = update);
      }
    });
  }

  Future<void> _downloadAndInstall(AppUpdate update) async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });
    try {
      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/simple-auth-app-v${update.version}.apk');

      final client = http.Client();
      try {
        final response = await client.send(
          http.Request('GET', Uri.parse(update.downloadUrl)),
        );
        if (response.statusCode != 200) {
          throw Exception('download failed');
        }
        final total = response.contentLength ?? 0;
        var received = 0;
        final sink = file.openWrite();
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (mounted && total > 0) {
            setState(() => _progress = received / total);
          }
        }
        await sink.close();
      } finally {
        client.close();
      }

      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = 1;
      });

      // Hand the APK to the Android installer. It replaces this app
      // with the new version; the old process closes during install
      // and the new version opens from the launcher / installer.
      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done && mounted) {
        setState(() {
          _error =
              'Download finished, but the installer could not open. '
              'Allow "Install unknown apps" for this app and try again.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'Update download failed. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = _update;
    if (update == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.field,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.accent2, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.system_update_alt,
                  color: AppColors.accent2,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Update available: v${update.version}',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _downloading
                  ? 'Downloading update… ${(_progress * 100).round()}%'
                  : 'Downloads and installs inside the app.',
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            if (_downloading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                color: AppColors.accent,
                backgroundColor: AppColors.background,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.accent2),
              ),
            ],
            const SizedBox(height: 14),
            GradientAuthButton(
              label: _downloading ? 'Downloading…' : 'Update now',
              onPressed:
                  _downloading ? null : () => _downloadAndInstall(update),
            ),
          ],
        ),
      ),
    );
  }
}
