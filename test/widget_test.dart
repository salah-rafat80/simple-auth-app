import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_auth_app/app.dart';
import 'package:simple_auth_app/features/auth/domain/entities/app_user.dart';
import 'package:simple_auth_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:simple_auth_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:simple_auth_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:simple_auth_app/features/auth/presentation/widgets/gradient_auth_button.dart';

/// In-memory repository so widget tests never touch the network.
class FakeAuthRepository implements AuthRepository {
  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    return AppUser(id: '1', email: email, fullName: 'Salah Rafat');
  }

  @override
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return SignUpResult(
      user: AppUser(id: '1', email: email, fullName: fullName),
      needsEmailConfirmation: false,
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  AppUser? get currentUser => null;
}

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(SignIn(repository), SignUp(repository)),
        child: const SimpleAuthApp(),
      ),
    );
  }

  testWidgets('shows the login screen first', (tester) async {
    await pumpApp(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.widgetWithText(GradientAuthButton, 'Sign In'), findsOneWidget);
  });

  testWidgets('validates empty login form', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(GradientAuthButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('navigates to create account and back', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsWidgets);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('signing up returns to the login screen', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Salah Rafat');
    await tester.enterText(fields.at(1), 'salah@example.com');
    await tester.enterText(fields.at(2), 'secret123');
    await tester.enterText(fields.at(3), 'secret123');

    await tester.tap(find.widgetWithText(GradientAuthButton, 'Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  test('cubit emits loading then success on sign in', () async {
    final repository = FakeAuthRepository();
    final cubit = AuthCubit(SignIn(repository), SignUp(repository));

    final expectation = expectLater(
      cubit.stream.map((state) => state.status),
      emitsInOrder([AuthStatus.loading, AuthStatus.success]),
    );
    await cubit.signIn(email: 'salah@example.com', password: 'secret123');
    await expectation;
    expect(cubit.state.user?.fullName, 'Salah Rafat');
    await cubit.close();
  });
}
