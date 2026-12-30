import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

void main() {
  runApp(BlocProvider(create: (_) => AuthBloc(), child: const SimpleAuthApp()));
}
