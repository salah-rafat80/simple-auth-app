import 'package:equatable/equatable.dart';

import '../../domain/entities/app_user.dart';

enum AuthStatus { initial, loading, success, failure }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.message,
    this.isSignUp = false,
  });

  final AuthStatus status;
  final AppUser? user;

  /// Success or failure text for the UI to show.
  final String? message;

  /// True when the last success came from creating an account.
  final bool isSignUp;

  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    String? message,
    bool? isSignUp,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      message: message ?? this.message,
      isSignUp: isSignUp ?? this.isSignUp,
    );
  }

  @override
  List<Object?> get props => [status, user, message, isSignUp];
}
