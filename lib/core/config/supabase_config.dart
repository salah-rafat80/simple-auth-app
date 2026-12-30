/// Supabase project settings, passed at run/build time so no keys are
/// committed to the repository:
///
/// ```bash
/// flutter run --dart-define-from-file=env.json
/// ```
///
/// Copy `env.example.json` to `env.json` (git-ignored) and fill in the
/// Project URL and anon/publishable key from the Supabase dashboard
/// (Project Settings -> API). The anon key is safe in client apps as
/// long as Row Level Security is enabled, which our migration does.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
