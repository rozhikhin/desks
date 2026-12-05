import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/features/auth/application/auth_service.dart';
import 'package:trello_clone/features/auth/domain/auth_failure.dart';
import 'package:trello_clone/features/auth/presentation/auth_failure_mapper.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_event.dart';
import 'package:trello_clone/features/auth/presentation/cubit/register_form_cubit.dart';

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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: BlocConsumer<RegisterFormCubit, RegisterFormState>(
              listenWhen: (previous, current) =>
                  previous.user != current.user ||
                  previous.failure != current.failure,
              listener: (context, state) {
                final user = state.user;
                if (user != null) {
                  context.read<AuthBloc>().add(AuthEvent.signedIn(user));
                  return;
                }
                if (state.failure is RegistrationSessionFailure) {
                  context.read<AuthBloc>().add(
                    const AuthEvent.registrationSessionFailed(),
                  );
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
                      onSubmitted: (_) => _submit(context),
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
                      onSubmitted: (_) => _submit(context),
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
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Зарегистрироваться'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: const Text('Уже есть аккаунт'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
