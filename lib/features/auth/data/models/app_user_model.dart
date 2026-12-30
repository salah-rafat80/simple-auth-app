import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/app_user.dart';

/// Builds an [AppUser] from a Supabase auth user plus its row in the
/// `profiles` table (when available).
abstract final class AppUserModel {
  static AppUser fromSupabase(User user, {Map<String, dynamic>? profile}) {
    final metadataName = user.userMetadata?['full_name'] as String?;
    return AppUser(
      id: user.id,
      email: user.email ?? (profile?['email'] as String? ?? ''),
      fullName: (profile?['full_name'] as String?) ?? metadataName,
    );
  }
}
