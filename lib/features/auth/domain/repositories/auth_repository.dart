import '../entities/app_user.dart';

/// Result of a sign-up attempt. When email confirmation is enabled in
/// Supabase there is no session yet, so [user] is null and the UI tells
/// the person to confirm their email first.
class SignUpResult {
  const SignUpResult({this.user, required this.needsEmailConfirmation});

  final AppUser? user;
  final bool needsEmailConfirmation;
}

abstract interface class AuthRepository {
  Future<AppUser> signIn({required String email, required String password});

  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// The currently signed-in user, if a session already exists.
  AppUser? get currentUser;
}
