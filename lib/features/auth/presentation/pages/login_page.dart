import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../cubit/auth_cubit.dart';
import '../widgets/auth_card.dart';
import '../widgets/brutalist_text_field.dart';
import '../widgets/gradient_auth_button.dart';
import '../widgets/neo_tokyo_background.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../updates/presentation/update_banner.dart';
import 'sign_up_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().signIn(
      email: _emailController.text.trim(),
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
          child: BlocListener<AuthCubit, AuthState>(
            listener: (context, state) {
              if (state.isSignUp) return;
              if (state.status == AuthStatus.success && state.user != null) {
                final user = state.user!;
                context.read<AuthCubit>().reset();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => HomePage(user: user)),
                );
              } else if (state.status == AuthStatus.failure) {
                _showMessage(state.message ?? '');
                context.read<AuthCubit>().reset();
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
                          title: 'Welcome back',
                          subtitle: 'Sign in to your account to continue.',
                        ),
                        const SizedBox(height: 28),
                        BrutalistTextField(
                          controller: _emailController,
                          label: 'Email address',
                          hint: 'you@example.com',
                          icon: LucideIcons.mail,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 18),
                        BrutalistTextField(
                          controller: _passwordController,
                          label: 'Password',
                          hint: 'Enter your password',
                          icon: LucideIcons.lock,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          validator: Validators.password,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => _showMessage(
                              'Password reset is not available yet.',
                            ),
                            child: const Text(
                              'Forgot password?',
                              style: TextStyle(color: AppColors.accent2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        BlocBuilder<AuthCubit, AuthState>(
                          builder: (context, state) {
                            return GradientAuthButton(
                              label: 'Sign In',
                              isLoading: state.isLoading && !state.isSignUp,
                              onPressed: _submit,
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              "Don't have an account?",
                              style: TextStyle(color: AppColors.muted),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SignUpPage(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Create account',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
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
