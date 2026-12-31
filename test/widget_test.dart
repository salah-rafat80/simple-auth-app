import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_auth_app/app.dart';
import 'package:simple_auth_app/features/auth/domain/entities/app_user.dart';
import 'package:simple_auth_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:simple_auth_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:simple_auth_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:simple_auth_app/features/admin/domain/admin_repository.dart';
import 'package:simple_auth_app/features/admin/presentation/cubit/admin_cubit.dart';
import 'package:simple_auth_app/features/auth/presentation/widgets/gradient_auth_button.dart';
import 'package:simple_auth_app/features/updates/data/update_checker.dart';
import 'package:simple_auth_app/features/tickets/domain/ticket.dart';
import 'package:simple_auth_app/features/tickets/domain/ticket_repository.dart';
import 'package:simple_auth_app/features/tickets/presentation/cubit/tickets_cubit.dart';

class FakeTicketRepository implements TicketRepository {
  @override
  Future<String?> login({
    required String empId,
    required String password,
  }) async => 'Tester - IT';
  @override
  Future<String?> restoreSession() async => null;
  @override
  Future<List<Ticket>> fetchTickets({String? status, String? factory}) async =>
      const [
        Ticket(
          issueNo: '1213',
          type: 'Printer',
          detail: 'Change ribbon',
          status: 'Waiting List',
          department: 'RNF - PPIC',
          factory: 'RNF',
        ),
      ];
  @override
  Future<TicketFormData> fetchUpdateForm(Ticket ticket) async => TicketFormData(
    action: Uri.parse('http://x/updateticket.php'),
    method: 'post',
    fields: const [],
  );
  @override
  Future<void> submitUpdate(
    TicketFormData form, {
    required String action,
    required String status,
    String? type,
  }) async {}
  @override
  Future<TicketFormData> fetchCreateForm() async => TicketFormData(
    action: Uri.parse('http://x/newticket.php'),
    method: 'post',
    fields: const [],
  );
  @override
  Future<void> submitCreate(
    TicketFormData form, {
    required String factory,
    required String type,
    required String detail,
  }) async {}
  @override
  Future<void> logout() async {}
}

/// In-memory repository so widget tests never touch the network.
class FakeAuthRepository implements AuthRepository {
  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    return AppUser(
      id: '1',
      email: email,
      fullName: 'Salah Rafat',
      role: UserRole.admin,
    );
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

class FakeAdminRepository implements AdminRepository {
  @override
  Future<List<AppUser>> listUsers() async => const [
    AppUser(
      id: '1',
      email: 'salah.test@example.com',
      fullName: 'Salah Test',
      role: UserRole.admin,
    ),
    AppUser(id: '2', email: 'user@example.com', fullName: 'Normal User'),
  ];

  @override
  Future<void> setRole(String userId, UserRole role) async {}

  @override
  Future<void> setActive(String userId, bool isActive) async {}
}

void main() {
  updateCheckerTests();
  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: repository),
          RepositoryProvider<AdminRepository>.value(
            value: FakeAdminRepository(),
          ),
          RepositoryProvider<TicketRepository>.value(
            value: FakeTicketRepository(),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => AuthCubit(SignIn(repository), SignUp(repository)),
            ),
            BlocProvider(create: (_) => AdminCubit(FakeAdminRepository())),
            BlocProvider(create: (_) => TicketsCubit(FakeTicketRepository())),
          ],
          child: const SimpleAuthApp(),
        ),
      ),
    );
  }

  testWidgets('shows the ticket login screen first', (tester) async {
    await pumpApp(tester);
    await tester.pump();

    expect(find.text('IT Tickets'), findsOneWidget);
    expect(find.text('Emp ID'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.widgetWithText(GradientAuthButton, 'Sign In'), findsOneWidget);
  });

  testWidgets('validates empty ticket login form', (tester) async {
    await pumpApp(tester);
    await tester.pump();

    await tester.tap(find.widgetWithText(GradientAuthButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Please enter your Emp ID'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('ticket login opens the dashboard', (tester) async {
    await pumpApp(tester);
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '9999');
    await tester.enterText(fields.at(1), 'secret');
    await tester.tap(find.widgetWithText(GradientAuthButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.textContaining('#1213'), findsOneWidget);
    expect(find.text('Waiting List'), findsWidgets);
  });

  Future<void> openNetworkTools(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.pump();
    await tester.tap(find.text('Network tools (Supabase sign-in)'));
    await tester.pumpAndSettle();
  }

  testWidgets('navigates to create account and back', (tester) async {
    await openNetworkTools(tester);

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
    await openNetworkTools(tester);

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

  testWidgets('admin sees the admin panel with all users', (tester) async {
    await openNetworkTools(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'salah.test@example.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.widgetWithText(GradientAuthButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Salah Rafat!'), findsOneWidget);
    expect(find.text('Admin Panel'), findsOneWidget);

    await tester.tap(find.text('Admin Panel'));
    await tester.pumpAndSettle();
    expect(find.text('Normal User'), findsOneWidget);
    expect(find.text('Active'), findsWidgets);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    // Sign out returns to the primary ticket login.
    expect(find.text('IT Tickets'), findsOneWidget);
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

void updateCheckerTests() {
  group('UpdateChecker.isNewerVersion', () {
    test('detects newer patch, minor and major', () {
      expect(UpdateChecker.isNewerVersion('1.0.1', '1.0.0'), isTrue);
      expect(UpdateChecker.isNewerVersion('1.1.0', '1.0.9'), isTrue);
      expect(UpdateChecker.isNewerVersion('2.0.0', '1.9.9'), isTrue);
    });
    test('same or older is not an update', () {
      expect(UpdateChecker.isNewerVersion('1.0.0', '1.0.0'), isFalse);
      expect(UpdateChecker.isNewerVersion('1.0.0', '1.0.1'), isFalse);
    });
  });
}
