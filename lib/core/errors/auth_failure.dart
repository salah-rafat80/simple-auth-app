/// A user-facing authentication failure with a message that is safe to
/// show in the UI.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
