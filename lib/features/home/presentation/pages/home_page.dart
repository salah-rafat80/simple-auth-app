import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../admin/presentation/cubit/admin_cubit.dart';
import '../../../admin/presentation/pages/admin_page.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/widgets/auth_card.dart';
import '../../../auth/presentation/widgets/gradient_auth_button.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../../../updates/presentation/update_banner.dart';

/// Shown after a successful sign-in. Admins also get the Admin Panel
/// button; normal users never see it (and Supabase RLS would refuse
/// them anyway).
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.fullName;
    return Scaffold(
      body: NeoTokyoBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: AuthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const UpdateBanner(),
                    AuthHeader(
                      title: name == null || name.isEmpty
                          ? 'Welcome!'
                          : 'Welcome, $name!',
                      subtitle: user.email,
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Chip(
                        avatar: Icon(
                          user.isAdmin
                              ? LucideIcons.shieldCheck
                              : LucideIcons.user,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        label: Text(user.isAdmin ? 'Admin' : 'User'),
                        backgroundColor: AppColors.field,
                        side: const BorderSide(color: AppColors.accent),
                        labelStyle: const TextStyle(color: AppColors.text),
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (user.isAdmin) ...[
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
                    ],
                    OutlinedButton.icon(
                      icon: const Icon(LucideIcons.logOut),
                      label: const Text('Sign out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent2,
                        side: const BorderSide(color: AppColors.accent2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        await context.read<AuthRepository>().signOut();
                        if (context.mounted) {
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
