import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../auth/presentation/widgets/auth_card.dart';
import '../../../auth/presentation/widgets/brutalist_text_field.dart';
import '../../../auth/presentation/widgets/gradient_auth_button.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../../../updates/presentation/update_banner.dart';
import '../cubit/tickets_cubit.dart';
import 'tickets_dashboard_page.dart';

/// Primary entry: sign in to the internal SAWATA IT Ticketing System
/// with Emp ID + password. Works only on the company network.
class TicketLoginPage extends StatefulWidget {
  const TicketLoginPage({super.key});

  @override
  State<TicketLoginPage> createState() => _TicketLoginPageState();
}

class _TicketLoginPageState extends State<TicketLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _empIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cubit = context.read<TicketsCubit>();
      final restored = await cubit.restore();
      if (!mounted) return;
      setState(() => _restoring = false);
      if (restored) _goDashboard();
    });
  }

  @override
  void dispose() {
    _empIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _goDashboard() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const TicketsDashboardPage()),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<TicketsCubit>().login(
      empId: _empIdController.text.trim(),
      password: _passwordController.text,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NeoTokyoBackground(
        child: SafeArea(
          child: BlocListener<TicketsCubit, TicketsState>(
            listenWhen: (a, b) => a.status != b.status,
            listener: (context, state) {
              if (_restoring) return;
              if (state.status == TicketsStatus.ready) {
                _goDashboard();
              } else if (state.status == TicketsStatus.failure &&
                  state.message != null) {
                _showMessage(state.message!);
              }
            },
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: AuthCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const UpdateBanner(),
                        const AuthHeader(
                          title: 'IT Tickets',
                          subtitle: 'SAWATA IT Ticketing System\nCompany network only',
                        ),
                        const SizedBox(height: 28),
                        BrutalistTextField(
                          controller: _empIdController,
                          label: 'Emp ID',
                          hint: 'Enter your employee ID',
                          icon: Icons.badge_outlined,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? 'Please enter your Emp ID'
                              : null,
                        ),
                        const SizedBox(height: 18),
                        BrutalistTextField(
                          controller: _passwordController,
                          label: 'Password',
                          hint: 'Enter your password',
                          icon: Icons.lock_outline,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Please enter your password'
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 24),
                        BlocBuilder<TicketsCubit, TicketsState>(
                          builder: (context, state) {
                            return GradientAuthButton(
                              label: 'Sign In',
                              isLoading: state.isLoading || _restoring,
                              onPressed: _submit,
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          icon: const Icon(
                            Icons.router_outlined,
                            color: AppColors.muted,
                            size: 18,
                          ),
                          label: const Text(
                            'Network tools (Supabase sign-in)',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const LoginPage(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
