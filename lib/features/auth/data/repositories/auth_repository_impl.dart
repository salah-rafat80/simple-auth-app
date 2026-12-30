import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/auth_failure.dart';
import '../../../../core/errors/friendly_error.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/supabase_auth_data_source.dart';
import '../models/app_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._dataSource);

  final SupabaseAuthDataSource _dataSource;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dataSource.signIn(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Sign in failed. Please try again.');
      }
      final profile = await _dataSource.fetchProfile(user.id);
      final appUser = AppUserModel.fromSupabase(user, profile: profile);
      if (!appUser.isActive) {
        await _dataSource.signOut();
        throw const AuthFailure(
          'Your account has been deactivated. Contact the admin.',
        );
      }
      return appUser;
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(friendlyErrorMessage(error));
    }
  }

  @override
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dataSource.signUp(
        fullName: fullName,
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Sign up failed. Please try again.');
      }
      // No session means Supabase is waiting for email confirmation.
      if (response.session == null) {
        return const SignUpResult(needsEmailConfirmation: true);
      }
      final profile = await _dataSource.fetchProfile(user.id);
      return SignUpResult(
        user: AppUserModel.fromSupabase(user, profile: profile),
        needsEmailConfirmation: false,
      );
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(friendlyErrorMessage(error));
    }
  }

  @override
  Future<void> signOut() => _dataSource.signOut();

  @override
  AppUser? get currentUser {
    final user = _dataSource.currentAuthUser;
    if (user == null) return null;
    return AppUserModel.fromSupabase(user);
  }

}
