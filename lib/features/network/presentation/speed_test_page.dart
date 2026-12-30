import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/widgets/auth_card.dart';
import '../../auth/presentation/widgets/gradient_auth_button.dart';
import '../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../data/speed_tester.dart';

/// Admin-only network speed test (latency, download, upload).
/// Only reachable from the dashboard when the account role is admin.
class SpeedTestPage extends StatefulWidget {
  const SpeedTestPage({super.key});

  @override
  State<SpeedTestPage> createState() => _SpeedTestPageState();
}

class _SpeedTestPageState extends State<SpeedTestPage> {
  final _tester = const SpeedTester();
  bool _running = false;
  String? _phase;
  SpeedResult? _result;
  String? _error;

  Future<void> _run() async {
    setState(() {
      _running = true;
      _error = null;
      _result = null;
      _phase = 'Starting…';
    });
    try {
      final result = await _tester.run(
        onPhase: (phase) {
          if (mounted) setState(() => _phase = phase);
        },
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _running = false;
        _phase = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _phase = null;
        _error = 'Speed test failed. Check your internet connection.';
      });
    }
  }

  Widget _metric(String label, String value, IconData icon) {
    return Card(
      color: AppColors.field,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.muted.withValues(alpha: 0.35)),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.accent),
        title: Text(label, style: const TextStyle(color: AppColors.muted)),
        trailing: Text(
          value,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Speed Test')),
      body: NeoTokyoBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: AuthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthHeader(
                    title: 'Network Speed',
                    subtitle: 'Admin tool — measures this phone\'s connection.',
                  ),
                  const SizedBox(height: 24),
                  if (_running) ...[
                    const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: Text(
                        _phase ?? '',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (result != null) ...[
                    _metric(
                      'Download',
                      '${result.downloadMbps.toStringAsFixed(1)} Mbps',
                      Icons.download_outlined,
                    ),
                    _metric(
                      'Upload',
                      '${result.uploadMbps.toStringAsFixed(1)} Mbps',
                      Icons.upload_outlined,
                    ),
                    _metric(
                      'Latency',
                      '${result.latencyMs} ms',
                      Icons.timer_outlined,
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.accent2),
                    ),
                    const SizedBox(height: 16),
                  ],
                  GradientAuthButton(
                    label: _running ? 'Testing…' : 'Start speed test',
                    onPressed: _running ? null : _run,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
