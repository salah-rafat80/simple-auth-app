import '../../../core/errors/auth_failure.dart';
import '../../../core/errors/friendly_error.dart';
import '../../auth/data/datasources/supabase_auth_data_source.dart';
import '../../auth/data/models/app_user_model.dart';
import '../../auth/domain/entities/app_user.dart';
import '../domain/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._dataSource);

  final SupabaseAuthDataSource _dataSource;

  @override
  Future<List<AppUser>> listUsers() async {
    try {
      final rows = await _dataSource.fetchAllProfiles();
      return rows.map(AppUserModel.fromProfile).toList();
    } catch (error) {
      throw AuthFailure(friendlyErrorMessage(error));
    }
  }

  @override
  Future<void> setRole(String userId, UserRole role) async {
    try {
      await _dataSource.updateProfilePermissions(
        userId,
        role: role == UserRole.admin ? 'admin' : 'user',
      );
    } catch (error) {
      throw AuthFailure(friendlyErrorMessage(error));
    }
  }

  @override
  Future<void> setActive(String userId, bool isActive) async {
    try {
      await _dataSource.updateProfilePermissions(userId, isActive: isActive);
    } catch (error) {
      throw AuthFailure(friendlyErrorMessage(error));
    }
  }
}
