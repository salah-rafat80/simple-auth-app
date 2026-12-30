import '../../auth/domain/entities/app_user.dart';

/// User management for admins. Every call is enforced again by Row
/// Level Security in Supabase, so a normal account cannot use these
/// even if it somehow reached the admin screen.
abstract interface class AdminRepository {
  Future<List<AppUser>> listUsers();

  Future<void> setRole(String userId, UserRole role);

  Future<void> setActive(String userId, bool isActive);
}
