import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_event.dart';
import 'auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

/// Handles the login and sign-up flows.
///
/// There is no backend yet, so submissions are simulated with a short
/// delay and always succeed once the form itself is valid. Replace
/// [_simulateRequest] with a real repository call when an API exists.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(const AuthInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
    on<SignUpSubmitted>(_onSignUpSubmitted);
    on<AuthReset>((_, emit) => emit(const AuthInitial()));
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await _simulateRequest();
    emit(
      const AuthSuccess(
        message: 'Welcome back! You have signed in successfully.',
        isSignUp: false,
      ),
    );
  }

  Future<void> _onSignUpSubmitted(
    SignUpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await _simulateRequest();
    emit(
      AuthSuccess(
        message: 'Account created successfully. Welcome, ${event.name}!',
        isSignUp: true,
      ),
    );
  }

  Future<void> _simulateRequest() =>
      Future<void>.delayed(const Duration(milliseconds: 900));
}
