import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/domain/backup_failure.dart';

/// Maps a typed [BackupFailure] 1-to-1 to the exact Russian UI message from
/// `openspec/specs/settings/spec.md`.
String mapBackupFailureToMessage(BackupFailure failure) {
  return switch (failure) {
    BackupDisabled() => 'Резервное копирование отключено',
    EmptyDirectoryPath() => 'Укажите каталог для резервных копий',
    InvalidDirectoryPath() => 'Укажите корректный абсолютный путь к каталогу',
    InvalidRetentionDays() => 'Укажите срок хранения от 1 до 3650 дней',
    DirectoryNotAccessible() =>
      'Не удалось открыть или создать каталог резервных копий',
    BackupAlreadyInProgress() => 'Резервное копирование уже выполняется',
    BackupFailed() => 'Не удалось создать резервную копию базы данных',
    BackupDatabaseFailure() => 'Не удалось сохранить или прочитать настройки',
  };
}

/// Maps a typed [DirectoryPickerFailure] 1-to-1 to the exact Russian UI
/// message from `openspec/specs/settings/spec.md`.
String mapDirectoryPickerFailureToMessage(DirectoryPickerFailure failure) {
  return switch (failure) {
    DirectoryPickerFailure.unavailable =>
      'Не удалось открыть диалог выбора каталога. Введите путь вручную.',
  };
}
