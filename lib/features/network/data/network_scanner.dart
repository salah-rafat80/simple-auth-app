import 'dart:async';
import 'dart:io';

/// One device found on the local network.
class NetworkDevice {
  const NetworkDevice({
    required this.ip,
    required this.name,
    required this.type,
    required this.openPorts,
    this.isGateway = false,
    this.isSelf = false,
  });

  final String ip;
  final String name;
  final String type;
  final List<int> openPorts;
  final bool isGateway;
  final bool isSelf;
}

/// Discovers devices on the phone's local /24 network by probing a
/// small set of common TCP ports, then resolves hostnames with
/// reverse DNS and guesses the device type from name/ports.
///
/// Honest limits: Android does not expose MAC addresses or ARP tables
/// to apps, and devices that refuse all probed ports stay invisible.
/// The gateway (.1) and this phone are always listed.
class NetworkScanner {
  const NetworkScanner();

  static const _ports = [80, 443, 22, 53, 8080, 445, 3389, 9100, 554, 62078];

  Future<String?> localIp() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        if (_isPrivate(addr.address)) return addr.address;
      }
    }
    return interfaces.isNotEmpty && interfaces.first.addresses.isNotEmpty
        ? interfaces.first.addresses.first.address
        : null;
  }

  bool _isPrivate(String ip) =>
      ip.startsWith('192.168.') ||
      ip.startsWith('10.') ||
      RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(ip);

  Future<List<NetworkDevice>> scan({
    void Function(int scanned, int total)? onProgress,
  }) async {
    final self = await localIp();
    if (self == null) return const [];
    final prefix = self.substring(0, self.lastIndexOf('.'));
    final gatewayIp = '$prefix.1';
    final hosts = [for (var i = 1; i <= 254; i++) '$prefix.$i'];
    final found = <NetworkDevice>[];
    var scanned = 0;

    const batchSize = 24;
    for (var start = 0; start < hosts.length; start += batchSize) {
      final batch = hosts.skip(start).take(batchSize);
      final results = await Future.wait(batch.map((ip) async {
        final open = await _openPorts(ip);
        scanned++;
        onProgress?.call(scanned, hosts.length);
        if (open.isEmpty && ip != self && ip != gatewayIp) return null;
        final name = await _hostname(ip);
        return NetworkDevice(
          ip: ip,
          name: name ??
              (ip == self
                  ? 'This phone'
                  : ip == gatewayIp
                      ? 'Gateway / Router'
                      : 'Unknown device'),
          type: _guessType(name, open, ip == gatewayIp, ip == self),
          openPorts: open,
          isGateway: ip == gatewayIp,
          isSelf: ip == self,
        );
      }));
      found.addAll(results.whereType<NetworkDevice>());
    }

    found.sort((a, b) {
      int rank(NetworkDevice d) => d.isGateway ? 0 : (d.isSelf ? 1 : 2);
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      return int.parse(a.ip.split('.').last)
          .compareTo(int.parse(b.ip.split('.').last));
    });
    return found;
  }

  Future<List<int>> _openPorts(String ip) async {
    final results = await Future.wait(_ports.map((port) async {
      try {
        final socket = await Socket.connect(
          ip,
          port,
          timeout: const Duration(milliseconds: 350),
        );
        socket.destroy();
        return port;
      } catch (_) {
        return null;
      }
    }));
    return results.whereType<int>().toList()..sort();
  }

  Future<String?> _hostname(String ip) async {
    try {
      final reversed = await InternetAddress(ip)
          .reverse()
          .timeout(const Duration(milliseconds: 600));
      final host = reversed.host;
      if (host == ip || host.isEmpty) return null;
      return host.split('.').first;
    } catch (_) {
      return null;
    }
  }

  String _guessType(
    String? name,
    List<int> ports,
    bool isGateway,
    bool isSelf,
  ) {
    if (isSelf) return 'Phone (this device)';
    if (isGateway) return 'Router / Gateway';
    final n = (name ?? '').toLowerCase();
    if (n.contains('iphone') || n.contains('android') || n.contains('galaxy') ||
        n.contains('redmi') || n.contains('pixel')) {
      return 'Phone';
    }
    if (n.contains('macbook') || n.contains('laptop') || n.contains('desktop') ||
        n.contains('pc') || ports.contains(3389)) {
      return 'Computer';
    }
    if (n.contains('printer') || ports.contains(9100)) return 'Printer';
    if (n.contains('cam') || ports.contains(554)) return 'Camera';
    if (n.contains('tv') || n.contains('chromecast')) return 'TV / Media';
    if (ports.contains(445)) return 'Computer / NAS';
    if (ports.contains(22)) return 'Server / Linux';
    if (ports.contains(80) || ports.contains(443) || ports.contains(8080)) {
      return 'Web device';
    }
    return 'Device';
  }
}
