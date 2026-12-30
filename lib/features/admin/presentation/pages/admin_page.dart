import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../cubit/admin_cubit.dart';

/// Admin-only user management, designed for a non-programmer:
/// every account is a card with a role dropdown (Admin / User) and an
/// Active switch. Turning Active off blocks that account from signing
/// in. Adding or fully deleting accounts is done in the Supabase
/// dashboard under Authentication -> Users.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Admin Panel'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Refresh',
            onPressed: () => context.read<AdminCubit>().loadUsers(),
          ),
        ],
      ),
      body: NeoTokyoBackground(
        child: SafeArea(
          child: BlocConsumer<AdminCubit, AdminState>(
            listener: (context, state) {
              if (state.status == AdminStatus.failure &&
                  state.message != null) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(state.message!)));
              }
            },
            builder: (context, state) {
              if (state.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                );
              }
              if (state.users.isEmpty) {
                return const Center(
                  child: Text(
                    'No users yet.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: state.users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  return _UserCard(user: state.users[index]);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.fullName;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.accent, width: 2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.accent2,
            offset: Offset(3, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                user.isAdmin ? LucideIcons.shieldCheck : LucideIcons.user,
                color: AppColors.accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name == null || name.isEmpty ? user.email : name,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      user.email,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Role', style: TextStyle(color: AppColors.text)),
              const SizedBox(width: 12),
              DropdownButton<UserRole>(
                value: user.role,
                dropdownColor: const Color(0xFF0A1430),
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  color: AppColors.text,
                ),
                icon: const Icon(
                  LucideIcons.chevronDown,
                  color: AppColors.accent,
                ),
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: UserRole.user, child: Text('User')),
                  DropdownMenuItem(value: UserRole.admin, child: Text('Admin')),
                ],
                onChanged: (role) {
                  if (role != null) {
                    context.read<AdminCubit>().setRole(user, role);
                  }
                },
              ),
              const Spacer(),
              const Text('Active', style: TextStyle(color: AppColors.text)),
              Switch(
                value: user.isActive,
                activeThumbColor: AppColors.accent,
                onChanged: (value) =>
                    context.read<AdminCubit>().setActive(user, value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
