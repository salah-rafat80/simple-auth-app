import 'dart:async';

import 'package:http/http.dart' as http;

/// Result of a network speed measurement.
class SpeedResult {
  const SpeedResult({
    required this.downloadMbps,
    required this.uploadMbps,
    required this.latencyMs,
  });

  final double downloadMbps;
  final double uploadMbps;
  final int latencyMs;
}

/// Measures latency, download and upload against Cloudflare's public
/// speed-test endpoints (speed.cloudflare.com). Admin-only feature in
/// the UI; this class just does the measurement.
class SpeedTester {
  const SpeedTester();

  static const _base = 'https://speed.cloudflare.com';

  Future<SpeedResult> run({
    void Function(String phase)? onPhase,
  }) async {
    final client = http.Client();
    try {
      onPhase?.call('Measuring latency…');
      final latency = await _latency(client);

      onPhase?.call('Measuring download…');
      final download = await _download(client);

      onPhase?.call('Measuring upload…');
      final upload = await _upload(client);

      return SpeedResult(
        downloadMbps: download,
        uploadMbps: upload,
        latencyMs: latency,
      );
    } finally {
      client.close();
    }
  }

  Future<int> _latency(http.Client client) async {
    final samples = <int>[];
    for (var i = 0; i < 4; i++) {
      final watch = Stopwatch()..start();
      await client
          .get(Uri.parse('$_base/__down?bytes=0'))
          .timeout(const Duration(seconds: 10));
      watch.stop();
      samples.add(watch.elapsedMilliseconds);
    }
    samples.sort();
    return samples[samples.length ~/ 2];
  }

  Future<double> _download(http.Client client) async {
    const bytes = 10000000; // 10 MB
    final watch = Stopwatch()..start();
    final response = await client
        .get(Uri.parse('$_base/__down?bytes=$bytes'))
        .timeout(const Duration(seconds: 60));
    watch.stop();
    final seconds = watch.elapsedMilliseconds / 1000;
    if (seconds <= 0) return 0;
    return response.bodyBytes.length * 8 / seconds / 1000000;
  }

  Future<double> _upload(http.Client client) async {
    const bytes = 2000000; // 2 MB
    final payload = List<int>.filled(bytes, 0);
    final watch = Stopwatch()..start();
    await client
        .post(Uri.parse('$_base/__up'), body: payload)
        .timeout(const Duration(seconds: 60));
    watch.stop();
    final seconds = watch.elapsedMilliseconds / 1000;
    if (seconds <= 0) return 0;
    return bytes * 8 / seconds / 1000000;
  }
}
