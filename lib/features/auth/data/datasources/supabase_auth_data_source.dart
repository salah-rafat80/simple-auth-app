import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/auth_failure.dart';

/// Talks to Supabase Auth and the `profiles` table. Nothing above the
/// data layer knows Supabase exists.
class SupabaseAuthDataSource {
  SupabaseAuthDataSource([SupabaseClient? client]) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client {
    if (!SupabaseConfig.isConfigured && _clientOverride == null) {
      throw const AuthFailure(
        'Supabase is not configured yet. Run the app with '
        '--dart-define-from-file=env.json (see README).',
      );
    }
    return _clientOverride ?? Supabase.instance.client;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<AuthResponse> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  User? get currentAuthUser {
    if (!SupabaseConfig.isConfigured && _clientOverride == null) return null;
    return _client.auth.currentUser;
  }

  /// The signed-in user's row from `public.profiles`, if it exists.
  /// The database trigger creates it on sign-up; this read is how the
  /// app shows the stored full name.
  Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    final rows = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  /// Every profile row. Row Level Security only returns all rows when
  /// the signed-in user is an admin; anyone else gets just their own.
  Future<List<Map<String, dynamic>>> fetchAllProfiles() async {
    final rows = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: true);
    return rows;
  }

  /// Updates role / active status. RLS + a database trigger reject this
  /// for non-admins, so the panel cannot be abused from a normal account.
  Future<void> updateProfilePermissions(
    String userId, {
    String? role,
    bool? isActive,
  }) async {
    await _client
        .from('profiles')
        .update({
          if (role != null) 'role': role,
          if (isActive != null) 'is_active': isActive,
        })
        .eq('id', userId);
  }
}
