import 'dart:async';

import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/presentation/auth_failure_mapper.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/auth/presentation/cubit/login_form_cubit.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Email and password sign-in for `/login`.
class LoginPage extends StatelessWidget {
  /// Guest screen. Creates its own [LoginFormCubit].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginFormCubit(context.read<AuthService>()),
      child: const _LoginForm(),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const new();

  void _submit(BuildContext context) {
    final cubit = context.read<LoginFormCubit>();
    if (cubit.state.isSubmitting) {
      return;
    }
    context.read<AuthBloc>().add(const AuthEvent.failureCleared());
    unawaited(cubit.submit());
  }

  void _openRegister(BuildContext context) {
    context.read<AuthBloc>().add(const AuthEvent.failureCleared());
    context.go('/register');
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
                child: BlocBuilder<LoginFormCubit, LoginFormState>(
                  builder: (context, state) {
                    final cubit = context.read<LoginFormCubit>();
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
                          textInputAction: TextInputAction.done,
                          onChanged: cubit.passwordChanged,
                          onSubmitted: (_) => _submit(context),
                        ),
                        const SizedBox(height: 12),
                        const _TransientAuthFailure(),
                        if (failure != null)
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
                              : const Text('Войти'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () => _openRegister(context),
                          child: const Text('Создать аккаунт'),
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

class _TransientAuthFailure extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final failure = switch (state) {
          AuthUnauthenticated(:final failure) => failure,
          _ => null,
        };
        if (failure == null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            mapAuthFailureToMessage(failure),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        );
      },
    );
  }
}
