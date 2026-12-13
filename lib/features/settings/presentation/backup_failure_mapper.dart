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
    EmptyRestoreFilePath() => 'Укажите файл резервной копии',
    InvalidRestoreFilePath() => 'Укажите корректный абсолютный путь к файлу',
    RestoreFileNotFound() => 'Выбранный файл резервной копии не найден',
    RestoreFileNotAccessible() =>
      'Не удалось прочитать выбранный файл резервной копии',
    CannotRestoreFromActiveDatabase() =>
      'Нельзя восстановить базу данных из текущего рабочего файла',
    InvalidBackupFile() =>
      'Выбранный файл не является корректной резервной копией Desks',
    UnsupportedBackupSchemaVersion() =>
      'Резервная копия создана более новой версией Desks. Обновите приложение.',
    RestoreAlreadyInProgress() => 'Восстановление базы данных уже выполняется',
    RestoreFailed() => 'Не удалось восстановить базу данных из резервной копии',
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

/// Maps a typed [FilePickerFailure] 1-to-1 to the exact Russian UI
/// message from `openspec/specs/settings/spec.md`.
String mapFilePickerFailureToMessage(FilePickerFailure failure) {
  return switch (failure) {
    FilePickerFailure.unavailable =>
      'Не удалось открыть диалог выбора файла. Введите путь вручную.',
  };
}
