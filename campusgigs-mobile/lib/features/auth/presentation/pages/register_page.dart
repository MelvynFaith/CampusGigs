import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/widgets/api_error_widget.dart';
import '../../application/usecases/register_usecase.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

final class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

final class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  String _selectedRole = 'ROLE_CLIENT';

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registration failed. Please try again.'),
            ),
          );
        }
      },
      buildWhen: (previous, current) =>
          previous.runtimeType != current.runtimeType,
      builder: (context, state) {
        final isLoading = state is AuthLoading;
        return Scaffold(
          backgroundColor: AppColors.ink,
          body: Stack(
            children: [
              Positioned(
                left: -60,
                top: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.lime.withValues(alpha: 0.14),
                  ),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: () => context.go(RouteConstants.login),
                              icon: const Icon(Icons.arrow_back_rounded),
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create account',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.h1
                                .copyWith(color: Colors.white, fontSize: 30),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Join as a client or freelancer.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 22),
                          AppCard(
                            padding: const EdgeInsets.all(20),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state is AuthFailure) ...[
                                    ApiErrorWidget(
                                      failure: state.failure,
                                      onRetry: _submit,
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                  _Label('Role'),
                                  Center(
                                    child: Segmented(
                                      options: const ['Client', 'Freelancer'],
                                      value: _selectedRole == 'ROLE_CLIENT'
                                          ? 'Client'
                                          : 'Freelancer',
                                      onChanged: (v) => setState(() =>
                                          _selectedRole = v == 'Client'
                                              ? 'ROLE_CLIENT'
                                              : 'ROLE_FREELANCER'),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  _Label('Username'),
                                  TextFormField(
                                    controller: _usernameController,
                                    decoration: const InputDecoration(
                                      hintText: 'jordanlee',
                                      prefixIcon:
                                          Icon(Icons.alternate_email_rounded),
                                    ),
                                    validator: _required,
                                  ),
                                  const SizedBox(height: 16),
                                  _Label('Full name'),
                                  TextFormField(
                                    controller: _fullNameController,
                                    decoration: const InputDecoration(
                                      hintText: 'Jordan Lee',
                                      prefixIcon: Icon(Icons.person_outline_rounded),
                                    ),
                                    validator: _required,
                                  ),
                                  const SizedBox(height: 16),
                                  _Label('Email'),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      hintText: 'you@campus.edu',
                                      prefixIcon: Icon(Icons.mail_outline_rounded),
                                    ),
                                    validator: _required,
                                  ),
                                  const SizedBox(height: 16),
                                  _Label('Password'),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      hintText: '••••••••',
                                      prefixIcon: Icon(Icons.lock_outline_rounded),
                                    ),
                                    validator: _required,
                                  ),
                                  const SizedBox(height: 24),
                                  CgButton.lime(
                                    label: 'Create account',
                                    trailingIcon: Icons.arrow_forward_rounded,
                                    loading: isLoading,
                                    onPressed: isLoading ? null : _submit,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: GestureDetector(
                              onTap: () => context.go(RouteConstants.login),
                              child: Text.rich(
                                TextSpan(
                                  text: 'Already have an account? ',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.7),
                                  ),
                                  children: const [
                                    TextSpan(
                                      text: 'Log in',
                                      style: TextStyle(
                                        color: AppColors.lime,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    context.read<AuthBloc>().add(
          AuthRegisterRequested(
            RegisterParams(
              username: _usernameController.text.trim(),
              email: _emailController.text.trim(),
              password: _passwordController.text,
              fullName: _fullNameController.text.trim(),
              roles: [_selectedRole],
            ),
          ),
        );
  }
}

final class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text.toUpperCase(), style: AppTextStyles.eyebrow),
    );
  }
}
