# Восстановление базы данных из резервной копии (`v1.2.0`)

Это предложение расширяет контракт подсистемы настроек и резервного копирования (`openspec/specs/settings/spec.md`), добавляя встроенное безопасное восстановление базы данных SQLite `app.db` из файла резервной копии как на экране `/settings`, так и на аварийном экране запуска `DatabaseFatalErrorApp`.

## Мотивация

* Сейчас пользователь может создавать резервные копии `app.db` из интерфейса `/settings`, но для восстановления вынужден вручную останавливать приложение, удалять sidecar-файлы SQLite (`-journal`, `-wal`, `-shm`) и копировать файл через терминал.
* Если `app.db` повреждена или пуста на старте, приложение показывает диагностический экран `DatabaseFatalErrorApp`, с которого удобно сразу выбрать проверенную резервную копию и запустить приложение без терминала.
* При восстановлении из более ранней схемы (например, `v1`) требуется автоматическое безопасное обновление схемы до актуальной версии `v2` до подмены активного файла.

## Изменения контракта

1. **Точки входа (`openspec/specs/settings/spec.md`):**
   * На экране `/settings` добавляется независимый блок **«Восстановление из резервной копии»**, доступный даже при снятом главном чекбоксе «Выполнять резервное копирование» (блокируется только на время активной операции сохранения, бэкапа или восстановления).
   * На экране `DatabaseFatalErrorApp` при известном `dbPath`, переданном построителе восстановления и причине, отличной от `DatabaseOpenFailed` (блокировка файла), доступен компактный блок выбора файла резервной копии (`FatalRestoreCard`), подтверждения и бесшовного запуска приложения после успешного восстановления.
2. **Нативный выбор файла на Linux (`openspec/platforms/linux_flutter.md`):**
   * В существующий GTK3-канал `ru.itwk.desks/desktop` без добавления сторонних пакетов в `pubspec.yaml` добавлен метод `pickBackupFile` (`GtkFileChooserNative`, `GTK_FILE_CHOOSER_ACTION_OPEN`) с фильтрами «Резервные копии Desks (*.db)» (`*.db`, `*.sqlite`, `*.sqlite3`, `app.db.pre-*Z`, `app.db.pre-*[0-9]`, исключающими `*.tmp` и sidecars) и «Все файлы» (`*`).
   * Порт `IBackupFilePicker` и ошибка `FilePickerFailure.unavailable`.
3. **Протокол безопасного атомарного восстановления (`SqliteBackupRestorer` и `AppReloadController`):**
   * Взаимное исключение в `BackupService`: параллельный запуск восстановления и резервного копирования запрещён (`restoreAlreadyInProgress` / `backupAlreadyInProgress`).
   * **Pre-flight и staging (до закрытия активной `AppDatabase`):**
     * Валидация пути (`BackupFilePath`: непустой абсолютный путь до 4096 символов без NUL); отклонение пути, совпадающего с активным `app.db` (включая симлинки и жёсткие ссылки `dev:inode`), с ошибкой `cannotRestoreFromActiveDatabase`.
     * В `Isolate.run`: проверка существования и типа файла (`restoreFileNotFound`, `restoreFileNotAccessible`), непустоты, открытие строго `OpenMode.readOnly` + `PRAGMA busy_timeout = 5000;` + `PRAGMA query_only = ON;`, `PRAGMA quick_check == 'ok'`, `PRAGMA user_version` (`1..AppDatabase.latestSchemaVersion`; `<= 0` → `invalidBackupFile`, `> latestSchemaVersion` → `unsupportedBackupSchemaVersion`), проверка обязательных таблиц и колонок Desks для версии (`users`, `boards`, `board_lists`, `cards`, при `v >= 2` — `backup_settings`), отсутствие посторонних `TRIGGER` / `VIEW` и `PRAGMA foreign_key_check` (0 нарушений).
     * Копирование через **SQLite Online Backup API** во временный `$dbPath.restore.<pid>.<nonce>.tmp` (`0600`) и повторная проверка `PRAGMA quick_check`.
     * Если версия схемы резервной копии `< latestSchemaVersion` (например, `v1`), на `.tmp`-файле в фоновом изоляте (`NativeDatabase.createInBackground`) выполняется миграция до `latestSchemaVersion` с повторной проверкой `quick_check`, схемы и `foreign_key_check`.
     * Создаётся защитная копия текущей `app.db` (`$dbPath.pre-restore-YYYYMMDDTHHMMSSZ`, с суффиксом при коллизии, права `0600`): в режиме строго `OpenMode.readOnly` + `PRAGMA query_only = ON` через SQLite Online Backup API для валидной БД без горячего журнала или побайтовым копированием `app.db` и sidecar-файлов (`-journal`, `-wal`, `-shm`) для повреждённой/пустой `app.db` или базы с горячим журналом. Эти служебные файлы, как и `app.db.pre-migration-v*`, не включаются в плановые бэкапы.
   * **Атомарная замена и живая перезагрузка (`AppReloadController`):**
     * Размонтирование дерева `DesksApp` с экраном прогресса «Восстановление базы данных...», `sl.reset()` (закрытие старой `AppDatabase` и сервисов), взятие эксклюзивной блокировки `FileLock.exclusive` на существующий `app.db`, удаление старых sidecar-файлов и маркеров миграции, атомарный `rename` временного файла в `app.db` (`chmod 0600`).
     * `DatabaseBootstrap.prepare(dbPath)` → открытие новой `AppDatabase` → повторная регистрация DI и `AuthEvent.started()` **без запуска `runStartupBackupIfEnabled()`** → перемонтирование `DesksApp` и показ `SnackBar` с итогом.
     * Если пользователь текущей сессии отсутствует в восстановленной БД, `SqliteAuthRepository.getCurrentUser()` удаляет осиротевший ключ GNOME Keyring и направляет на `/login`.
     * При любом сбое фазы замены выполняется автоматический откат из `pre-restore` (включая sidecar-файлы или удаление подменённой `app.db` при отсутствии исходного файла) с возвратом `BackupFailure.restoreFailed` и показом ошибки в `SnackBar` на перемонтированном UI (либо переход к `DatabaseFatalErrorApp` с `logPath` и `FatalRestoreCard`, если откат невозможен).
4. **Версия:** `1.2.0+5` (схема БД остаётся `schemaVersion = 2`, миграция схемы не требуется).

## Влияние на файлы и документацию

* `openspec/specs/settings/spec.md`, `openspec/specs/use_cases.md`, `openspec/platforms/linux_flutter.md`, `openspec/project.md`, `openspec/roadmap.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.2.0+5`), `lib/core/config/app_info.dart` (`1.2.0`).
* `linux/runner/desktop_platform_channel.cc`, `lib/core/platform/desktop_platform_channel.dart`.
* `lib/core/database/{app_reload_controller.dart,database_fatal_error_app.dart}`, `lib/core/di/injection.dart`, `lib/app.dart`, `lib/main.dart`.
* `lib/features/settings/{domain,application,infrastructure,presentation}/`.
* `test/`, `integration_test/app_test.dart`, `tool/capture_screenshots_test.dart`, `tool/generate_diagrams.py`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `linux/packaging/deb.md`, `docs/README.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
