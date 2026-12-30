import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/app_user.dart';

/// Builds an [AppUser] from a Supabase auth user plus its row in the
/// `profiles` table (when available), or from a profile row alone.
abstract final class AppUserModel {
  static AppUser fromSupabase(User user, {Map<String, dynamic>? profile}) {
    final metadataName = user.userMetadata?['full_name'] as String?;
    return AppUser(
      id: user.id,
      email: user.email ?? (profile?['email'] as String? ?? ''),
      fullName: (profile?['full_name'] as String?) ?? metadataName,
      role: _roleFrom(profile?['role'] as String?),
      isActive: (profile?['is_active'] as bool?) ?? true,
    );
  }

  static AppUser fromProfile(Map<String, dynamic> profile) {
    return AppUser(
      id: profile['id'] as String,
      email: (profile['email'] as String?) ?? '',
      fullName: profile['full_name'] as String?,
      role: _roleFrom(profile['role'] as String?),
      isActive: (profile['is_active'] as bool?) ?? true,
    );
  }

  static UserRole _roleFrom(String? role) {
    return role == 'admin' ? UserRole.admin : UserRole.user;
  }
}
