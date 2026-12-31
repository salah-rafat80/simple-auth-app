import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/tickets/presentation/pages/ticket_login_page.dart';

class SimpleAuthApp extends StatelessWidget {
  const SimpleAuthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IT Tickets',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const TicketLoginPage(),
    );
  }
}
