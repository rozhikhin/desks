import 'dart:async';

import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:desks/features/settings/application/backup_service.dart';
import 'package:desks/features/settings/presentation/backup_failure_mapper.dart';
import 'package:desks/features/settings/presentation/cubit/backup_settings_cubit.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Application settings screen for `/settings`.
class SettingsPage extends StatelessWidget {
  /// Protected screen accessible when [AuthBloc] is [AuthAuthenticated].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    return switch (auth) {
      AuthAuthenticated() => _buildAuthenticated(context),
      AuthUnknown() || AuthUnauthenticated() => const Scaffold(),
    };
  }

  Widget _buildAuthenticated(BuildContext context) {
    final backupService = context.read<BackupService>();
    final directoryPicker = context.read<IDirectoryPicker>();
    return BlocProvider<BackupSettingsCubit>(
      create: (_) {
        final cubit = BackupSettingsCubit(
          backupService: backupService,
          directoryPicker: directoryPicker,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatefulWidget {
  const new();

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  late final TextEditingController _directoryController;
  late final TextEditingController _retentionController;
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    final state = context.read<BackupSettingsCubit>().state;
    _directoryController = TextEditingController(text: state.directoryPath);
    _retentionController = TextEditingController(text: state.retentionDaysText);
    _lastSyncedRevision = state.externalTextRevision;
  }

  @override
  void dispose() {
    _directoryController.dispose();
    _retentionController.dispose();
    super.dispose();
  }

  void _syncControllers(BackupSettingsState state) {
    if (state.externalTextRevision == _lastSyncedRevision) {
      return;
    }
    _lastSyncedRevision = state.externalTextRevision;
    if (_directoryController.text != state.directoryPath) {
      _directoryController.text = state.directoryPath;
    }
    if (_retentionController.text != state.retentionDaysText) {
      _retentionController.text = state.retentionDaysText;
    }
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/boards');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () => _goBack(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Настройки'),
        actions: const [AppMenuButton(showSettings: false)],
      ),
      body: BlocConsumer<BackupSettingsCubit, BackupSettingsState>(
        listenWhen: (previous, current) =>
            previous.externalTextRevision != current.externalTextRevision,
        listener: (_, state) => _syncControllers(state),
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final cubit = context.read<BackupSettingsCubit>();
          final isBusy = state.isSaving || state.isBackingUp;
          final fieldsEnabled = state.isEnabled && !isBusy;
          final canRunManualBackup = fieldsEnabled && !state.hasUnsavedChanges;
          final colorScheme = Theme.of(context).colorScheme;
          final textTheme = Theme.of(context).textTheme;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Card.outlined(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Резервное копирование',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'В резервную копию включается файл базы данных '
                          'app.db (учётные записи, доски, колонки, карточки и '
                          'настройки). Сессия GNOME Keyring в резервную копию '
                          'не включается.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (state.loadFailure != null) ...[
                          Text(
                            mapBackupFailureToMessage(state.loadFailure!),
                            style: TextStyle(color: colorScheme.error),
                          ),
                          const SizedBox(height: 12),
                        ],
                        CheckboxListTile(
                          key: const Key('backup_enabled_checkbox'),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: state.isEnabled,
                          onChanged: isBusy
                              ? null
                              : (value) => cubit.enabledChanged(value ?? false),
                          title: const Text('Выполнять резервное копирование'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                key: const Key('backup_directory_field'),
                                controller: _directoryController,
                                enabled: fieldsEnabled,
                                decoration: InputDecoration(
                                  labelText: 'Каталог для резервных копий',
                                  hintText: '/home/user/backups/desks',
                                  errorText: state.directoryError,
                                ),
                                onChanged: cubit.directoryPathChanged,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: OutlinedButton.icon(
                                key: const Key('backup_pick_directory_button'),
                                onPressed: fieldsEnabled
                                    ? () => unawaited(cubit.pickDirectory())
                                    : null,
                                icon: const Icon(Icons.folder_open),
                                label: const Text('Выбрать...'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CheckboxListTile(
                          key: const Key('backup_on_startup_checkbox'),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: state.backupOnStartup,
                          onChanged: fieldsEnabled
                              ? (value) =>
                                    cubit.backupOnStartupChanged(value ?? false)
                              : null,
                          title: const Text(
                            'Делать резервное копирование после запуска '
                            'приложения',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('backup_retention_days_field'),
                          controller: _retentionController,
                          enabled: fieldsEnabled,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Хранить резервные копии (дней)',
                            helperText:
                                'Копии старше указанного срока удаляются '
                                'автоматически после создания новой копии',
                            errorText: state.retentionDaysError,
                          ),
                          onChanged: cubit.retentionDaysChanged,
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            FilledButton(
                              key: const Key('backup_save_button'),
                              onPressed: isBusy
                                  ? null
                                  : () => unawaited(cubit.save()),
                              child: state.isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Сохранить настройки'),
                            ),
                            FilledButton.tonalIcon(
                              key: const Key('backup_run_now_button'),
                              onPressed: canRunManualBackup
                                  ? () => unawaited(cubit.runManualBackup())
                                  : null,
                              icon: state.isBackingUp
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.backup_outlined),
                              label: const Text(
                                'Создать резервную копию сейчас',
                              ),
                            ),
                          ],
                        ),
                        if (state.isEnabled &&
                            state.hasUnsavedChanges &&
                            !isBusy) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Сохраните изменения настроек перед ручным '
                            'копированием',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (state.isBackingUp) ...[
                          const SizedBox(height: 16),
                          const Text('Выполняется резервное копирование...'),
                        ],
                        if (state.actionFailure != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            mapBackupFailureToMessage(state.actionFailure!),
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ],
                        if (state.infoMessage != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            state.infoMessage!,
                            style: TextStyle(color: colorScheme.primary),
                          ),
                        ],
                        if (state.warningMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            state.warningMessage!,
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ],
                        _StartupBackupStatusBanner(
                          status: state.lastRunStatus,
                          showWhenManualIdle:
                              state.infoMessage == null &&
                              state.actionFailure == null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StartupBackupStatusBanner extends StatelessWidget {
  const new({required this.status, required this.showWhenManualIdle});

  final BackupRunStatus status;
  final bool showWhenManualIdle;

  @override
  Widget build(BuildContext context) {
    if (!showWhenManualIdle) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    return switch (status) {
      BackupRunSucceeded(trigger: BackupTrigger.startup, :final result) =>
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            'При запуске: '
            '${BackupSettingsCubit.formatBackupSuccessMessage(result)}',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
      BackupRunFailed(trigger: BackupTrigger.startup, :final failure) =>
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            'Ошибка копирования при запуске: '
            '${mapBackupFailureToMessage(failure)}',
            style: TextStyle(color: colorScheme.error),
          ),
        ),
      _ => const SizedBox.shrink(),
    };
  }
}
