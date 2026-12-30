import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../admin/presentation/cubit/admin_cubit.dart';
import '../../../admin/presentation/pages/admin_page.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/widgets/auth_card.dart';
import '../../../auth/presentation/widgets/gradient_auth_button.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../../../network/data/network_scanner.dart';
import '../../../network/presentation/speed_test_page.dart';
import '../../../updates/presentation/update_banner.dart';

/// Network dashboard shown after sign-in: discover devices on the
/// local network (name, type, IP). The speed test is an admin-only
/// permission; normal users see it locked.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scanner = const NetworkScanner();
  List<NetworkDevice> _devices = const [];
  bool _scanning = false;
  double _progress = 0;
  String? _scanError;

  Future<void> _scan() async {
    setState(() {
      _scanning = true;
      _progress = 0;
      _scanError = null;
    });
    try {
      final devices = await _scanner.scan(
        onProgress: (done, total) {
          if (mounted) setState(() => _progress = done / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _scanning = false;
        if (devices.isEmpty) {
          _scanError =
              'No network found. Connect to Wi-Fi and try again.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _scanError = 'Scan failed. Check your Wi-Fi connection.';
      });
    }
  }

  IconData _deviceIcon(NetworkDevice device) {
    if (device.isGateway) return Icons.router_outlined;
    if (device.isSelf) return Icons.smartphone_outlined;
    return switch (device.type) {
      'Phone' => Icons.smartphone_outlined,
      'Computer' || 'Computer / NAS' => Icons.computer_outlined,
      'Printer' => Icons.print_outlined,
      'Camera' => Icons.videocam_outlined,
      'TV / Media' => Icons.tv_outlined,
      'Server / Linux' => Icons.dns_outlined,
      _ => Icons.devices_other_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final name = user.fullName;
    return Scaffold(
      body: NeoTokyoBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const UpdateBanner(),
                AuthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthHeader(
                        title: name == null || name.isEmpty
                            ? 'Network Dashboard'
                            : 'Welcome, $name!',
                        subtitle: user.email,
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Chip(
                          avatar: Icon(
                            user.isAdmin
                                ? Icons.admin_panel_settings_outlined
                                : Icons.person_outline,
                            size: 18,
                            color: AppColors.accent,
                          ),
                          label: Text(user.isAdmin ? 'Admin' : 'User'),
                          backgroundColor: AppColors.field,
                          side: const BorderSide(color: AppColors.accent),
                          labelStyle:
                              const TextStyle(color: AppColors.text),
                        ),
                      ),
                      const SizedBox(height: 24),
                      GradientAuthButton(
                        label: _scanning
                            ? 'Scanning… ${(_progress * 100).round()}%'
                            : 'Discover devices',
                        onPressed: _scanning ? null : _scan,
                      ),
                      if (_scanning) ...[
                        const SizedBox(height: 14),
                        LinearProgressIndicator(
                          value: _progress,
                          color: AppColors.accent,
                          backgroundColor: AppColors.field,
                        ),
                      ],
                      if (_scanError != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _scanError!,
                          style: const TextStyle(color: AppColors.accent2),
                        ),
                      ],
                      if (_devices.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          '${_devices.length} device(s) on your network',
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ..._devices.map(
                          (device) => Card(
                            color: AppColors.field,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: device.isGateway
                                    ? AppColors.accent
                                    : AppColors.muted
                                        .withValues(alpha: 0.35),
                              ),
                            ),
                            child: ListTile(
                              leading: Icon(
                                _deviceIcon(device),
                                color: AppColors.accent,
                              ),
                              title: Text(
                                device.name,
                                style:
                                    const TextStyle(color: AppColors.text),
                              ),
                              subtitle: Text(
                                '${device.type} • ${device.ip}'
                                '${device.openPorts.isEmpty ? '' : ' • ports ${device.openPorts.join(', ')}'}',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.circle,
                                size: 10,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (user.isAdmin) ...[
                        GradientAuthButton(
                          label: 'Speed test (Admin)',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SpeedTestPage(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        GradientAuthButton(
                          label: 'Admin Panel',
                          onPressed: () {
                            context.read<AdminCubit>().loadUsers();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const AdminPage(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        const ListTile(
                          leading: Icon(
                            Icons.lock_outline,
                            color: AppColors.muted,
                          ),
                          title: Text(
                            'Speed test',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          subtitle: Text(
                            'Admin permission required',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      OutlinedButton.icon(
                        icon: const Icon(Icons.logout),
                        label: const Text('Sign out'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.accent2,
                          side:
                              const BorderSide(color: AppColors.accent2),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          await context
                              .read<AuthRepository>()
                              .signOut();
                          if (context.mounted) {
                            Navigator.of(context)
                                .popUntil((r) => r.isFirst);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
