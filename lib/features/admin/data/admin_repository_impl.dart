import '../../auth/data/datasources/supabase_auth_data_source.dart';
import '../../auth/data/models/app_user_model.dart';
import '../../auth/domain/entities/app_user.dart';
import '../domain/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._dataSource);

  final SupabaseAuthDataSource _dataSource;

  @override
  Future<List<AppUser>> listUsers() async {
    final rows = await _dataSource.fetchAllProfiles();
    return rows.map(AppUserModel.fromProfile).toList();
  }

  @override
  Future<void> setRole(String userId, UserRole role) {
    return _dataSource.updateProfilePermissions(
      userId,
      role: role == UserRole.admin ? 'admin' : 'user',
    );
  }

  @override
  Future<void> setActive(String userId, bool isActive) {
    return _dataSource.updateProfilePermissions(userId, isActive: isActive);
  }
}
