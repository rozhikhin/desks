import 'dart:async';

import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/presentation/auth_failure_mapper.dart';
import 'package:desks/features/auth/presentation/cubit/register_form_cubit.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Registration form for `/register`.
class RegisterPage extends StatelessWidget {
  /// Guest screen. Creates its own [RegisterFormCubit].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RegisterFormCubit(context.read<AuthService>()),
      child: const _RegisterForm(),
    );
  }
}

class _RegisterForm extends StatelessWidget {
  const new();

  void _submit(BuildContext context) {
    final cubit = context.read<RegisterFormCubit>();
    if (cubit.state.isSubmitting) {
      return;
    }
    unawaited(cubit.submit());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: BlocConsumer<RegisterFormCubit, RegisterFormState>(
                  listenWhen: (previous, current) =>
                      previous.failure != current.failure,
                  listener: (context, state) {
                    if (state.failure is RegistrationSessionFailure) {
                      context.go('/login');
                    }
                  },
                  builder: (context, state) {
                    final cubit = context.read<RegisterFormCubit>();
                    final failure = state.failure;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          decoration: InputDecoration(
                            labelText: 'Email',
                            errorText: state.emailError,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onChanged: cubit.emailChanged,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            labelText: 'Пароль',
                            errorText: state.passwordError,
                          ),
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          onChanged: cubit.passwordChanged,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            labelText: 'Повторите пароль',
                            errorText: state.confirmPasswordError,
                          ),
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onChanged: cubit.confirmPasswordChanged,
                          onSubmitted: (_) => _submit(context),
                        ),
                        const SizedBox(height: 12),
                        if (failure != null &&
                            failure is! RegistrationSessionFailure)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              mapAuthFailureToMessage(failure),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        FilledButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () => _submit(context),
                          child: state.isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Зарегистрироваться'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () => context.go('/login'),
                          child: const Text('Уже есть аккаунт'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: AppMenuButton(showSettings: false),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
