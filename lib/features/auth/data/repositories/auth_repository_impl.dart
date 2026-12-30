import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/auth_failure.dart';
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
    } on AuthException catch (error) {
      throw AuthFailure(_friendlyMessage(error));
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
    } on AuthException catch (error) {
      throw AuthFailure(_friendlyMessage(error));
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

  String _friendlyMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (message.contains('already registered') ||
        message.contains('already exists')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (message.contains('email not confirmed')) {
      return 'Please confirm your email first, then sign in.';
    }
    if (message.contains('password should be')) {
      return 'Password is too weak. Use at least 6 characters.';
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'Too many attempts. Wait a minute and try again.';
    }
    return error.message;
  }
}
