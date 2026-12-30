import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/auth_failure.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_state.dart';

export 'auth_state.dart';

/// Drives the login and create-account screens. The UI only calls
/// [signIn] / [signUp] and reacts to [AuthState]; all Supabase work
/// happens behind the use cases.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._signIn, this._signUp) : super(const AuthState());

  final SignIn _signIn;
  final SignUp _signUp;

  Future<void> signIn({required String email, required String password}) async {
    emit(state.copyWith(status: AuthStatus.loading, isSignUp: false));
    try {
      final user = await _signIn(email: email, password: password);
      final name = user.fullName;
      emit(
        state.copyWith(
          status: AuthStatus.success,
          user: user,
          message: name == null || name.isEmpty
              ? 'Welcome back! You have signed in successfully.'
              : 'Welcome back, $name!',
          isSignUp: false,
        ),
      );
    } on AuthFailure catch (error) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: error.message,
          isSignUp: false,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: 'Something went wrong. Check your connection and retry.',
          isSignUp: false,
        ),
      );
    }
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    emit(state.copyWith(status: AuthStatus.loading, isSignUp: true));
    try {
      final result = await _signUp(
        fullName: fullName,
        email: email,
        password: password,
      );
      emit(
        state.copyWith(
          status: AuthStatus.success,
          user: result.user,
          message: result.needsEmailConfirmation
              ? 'Account created. Check your email to confirm it, '
                    'then sign in.'
              : 'Account created successfully. Welcome, $fullName!',
          isSignUp: true,
        ),
      );
    } on AuthFailure catch (error) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: error.message,
          isSignUp: true,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          message: 'Something went wrong. Check your connection and retry.',
          isSignUp: true,
        ),
      );
    }
  }

  /// Clears a handled success/failure so listeners do not react twice.
  void reset() => emit(const AuthState());
}
