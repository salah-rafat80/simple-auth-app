import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'features/auth/data/datasources/supabase_auth_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/auth_usecases.dart';
import 'features/admin/data/admin_repository_impl.dart';
import 'features/admin/domain/admin_repository.dart';
import 'features/admin/presentation/cubit/admin_cubit.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/tickets/data/ticket_repository_impl.dart';
import 'features/tickets/domain/ticket_repository.dart';
import 'features/tickets/presentation/cubit/tickets_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  }

  final dataSource = SupabaseAuthDataSource();
  final authRepository = AuthRepositoryImpl(dataSource);
  final adminRepository = AdminRepositoryImpl(dataSource);
  final ticketRepository = TicketRepositoryImpl();

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<AdminRepository>.value(value: adminRepository),
        RepositoryProvider<TicketRepository>.value(value: ticketRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                AuthCubit(SignIn(authRepository), SignUp(authRepository)),
          ),
          BlocProvider(create: (_) => AdminCubit(adminRepository)),
          BlocProvider(create: (_) => TicketsCubit(ticketRepository)),
        ],
        child: const SimpleAuthApp(),
      ),
    ),
  );
}
