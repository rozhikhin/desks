# Профиль платформы: Linux Desktop (Flutter)

Этот документ задаёт платформенно-зависимую реализацию продуктовых спецификаций (`openspec/specs/`) для целевой десктопной поставки на **Ubuntu 22.04 / 24.04 LTS (x64)**. Архитектура кода по слоям описана в [desks_flutter.md](../../desks_flutter.md), сборка `.deb` — в [linux/packaging/deb.md](../../linux/packaging/deb.md).

## 1. Идентификаторы, процесс и пути хранения

* **ОС и архитектура:** Ubuntu 22.04 / 24.04 LTS, `x64`, Flutter Linux Desktop (Android, iOS и Web в рамках этого профиля не собираются).
* **Пакет Dart / организация:** `desks` / `ru.itwk`.
* **Linux-идентификаторы (`linux/CMakeLists.txt`):**
  * `Release`: `APPLICATION_ID = ru.itwk.desks`
  * `Debug` / `Profile`: `APPLICATION_ID = ru.itwk.desks.dev` (валидный rDNS для `GtkApplication` / `g_application_id_is_valid`, изолирующий разработку от установленного пакета)
  * `BINARY_NAME = desks`, заголовок окна — «Доски».
* **Один экземпляр (`linux/runner/my_application.cc`):** один процесс на пользовательском D-Bus session и одно `GtkWindow` (без `G_APPLICATION_NON_UNIQUE`). Повторный запуск фокусирует существующее окно через `gtk_window_present` и завершается с кодом `0`. Повторная активация, пришедшая до первого кадра, откладывается через `first_frame_received` / `present_after_first_frame` до сигнала `first-frame`. `argc == 0` при разборе `argv` защищён.
* **Каталоги XDG:**
  * База SQLite (`path_provider`, `path_provider_linux` 2.2.2): `<applicationSupportDirectory>/app.db` — `~/.local/share/ru.itwk.desks/app.db` (`Release`) или `~/.local/share/ru.itwk.desks.dev/app.db` (`Debug`/`Profile`).
  * Ротируемый лог (`AppLogger`): `$XDG_STATE_HOME/<appId>/desks.log` (по умолчанию `~/.local/state/ru.itwk.desks/desks.log` или `.dev`), до 2 файлов по 1 МБ, с редактированием email, токенов и PBKDF2-хешей.
* **GNOME Keyring:** `flutter_secure_storage` через `libsecret` (`org.freedesktop.secrets`), единственный ключ `current_user_id` (`Release`) или `current_user_id.dev` (`Debug`/`Profile`). Фолбэк в открытый файл запрещён.

## 2. Стек и зависимости (`pubspec.yaml`)

* **SDK:** Flutter `>=3.50.0 <4.0.0`, Dart 3, Null Safety, `flutter_localizations` (`Locale('ru')`).
* **State management:** `flutter_bloc` + `bloc_concurrency` (`sequential()` в `BoardDetailBloc` для `reorderLists` и `moveCard`).
* **БД:** `drift` с нативным `libsqlite3.so`, поставляемым пакетом `sqlite3` через Native Assets hook Flutter (EOL-пакет `sqlite3_flutter_libs` удалён).
* **Безопасность и идентификаторы:** `cryptography` (PBKDF2-HMAC-SHA256), `flutter_secure_storage`, `uuid` (UUID v4).
* **Прочие:** `go_router`, `fpdart`, `freezed`, `get_it` (ручная регистрация; `json_serializable` и `injectable` запрещены), `path_provider`, `path`.
* **Встроенная типографика (`assets/fonts/`):** 4 статических (`variable=False`) TTF-файла **Golos Text** с поддержкой `en` + `ru` (`GolosText-Regular.ttf`, `GolosText-Medium.ttf`, `GolosText-SemiBold.ttf`, `GolosText-Bold.ttf`, веса `400/500/600/700`) и лицензия SIL Open Font License 1.1 (`assets/fonts/OFL-GolosText.txt`), зарегистрированные в `pubspec.yaml` и `LicenseRegistry` (`AppTheme.registerLicenses()`). Сторонние пакеты вроде `google_fonts` запрещены.
* **Системные пакеты Ubuntu:** `libsecret-1-dev` (плюс `binutils` и `dpkg` для сборки `.deb`; `dbus-x11` и `xvfb` для e2e-тестов).

## 3. Адаптация правил Auth и валидации

* **Длина строк:** в Dart-домене (`EmailAddress`, `Password`, `BoardTitle`, `ListTitle`, `CardTitle`, `CardDescription`) длина проверяется через `String.length` (UTF-16 code units). В UI-полях `TextField` не задаётся `maxLength`, чтобы пользователь получал явную доменную ошибку вместо тихого усечения. При работе с текстом из BMP (ASCII и кириллица) поведение совпадает с Unicode code points (`openspec/project.md`).
* **Хеш пароля (`PasswordHasher`):**
  * Алгоритм: PBKDF2-HMAC-SHA256, `100 000` итераций, соль 16 байт (`Random.secure()`), хеш 32 байта.
  * Формат в `users.password_hash`: `pbkdf2_sha256$100000$<salt_base64>$<hash_base64>` (Base64 RFC 4648 с padding).
  * Выполнение вынесено из UI-изолята через `Isolate.run(...)`; сравнение за постоянное время; строки с числом итераций `< 1` или `> 1 000 000` отклоняются до запуска изолята.
  * В `SqliteAuthRepository.login` при отсутствии пользователя выполняется фиктивная PBKDF2-проверка (`_dummyPasswordHash`) для выравнивания времени ответа.
* **Сериализация сессии:** `AuthService` сериализует операции чтения/записи сессии и публикует `sessionChanges` в `AuthBloc`, чтобы вход/выход после закрытия формы не терялись. Пароль маскируется (`***`) в `ValueFailure` и `toString()`.
* **Адаптация маршрутов (`go_router`):** при невалидном `boardId` (ошибка `UniqueId.fromUniqueString`) `BoardDetailPage` перенаправляет на `/boards`.

## 4. Надёжность SQLite, bootstrap и диагностика

* **Версия схемы:** единый источник истины — `AppDatabase.latestSchemaVersion` (`3`), эталоны — `drift_schemas/drift_schema_v1.json`, `drift_schemas/drift_schema_v2.json` и `drift_schemas/drift_schema_v3.json`, проверка — `SchemaVerifier` (`test/core/database/schema_migration_test.dart`, включая миграции `v1 → v3` и `v2 → v3` с добавлением таблицы `backup_settings` и nullable-колонок `color_hex` в `board_lists` и `cards`).
* **Параметры соединения (`beforeOpen`):** `PRAGMA foreign_keys = ON;` и `PRAGMA busy_timeout = 5000;`.
* **Bootstrap-фаза (`DatabaseBootstrap`) до монтирования `GoRouter`:**
  1. Для существующего `app.db` проверяется `lengthSync() > 0`, файл открывается в `OpenMode.readWrite` (crash-recovery hot `-journal` или WAL/`-wal`/`-shm`), выполняется `PRAGMA quick_check`, затем соединение переводится в `PRAGMA query_only = ON`.
  2. Читается `PRAGMA user_version`. Непустая существующая БД с `user_version <= 0` отклоняется как `corruptedDatabase`.
  3. Если `0 < user_version < targetSchemaVersion`: при наличии активного маркера `app.db.migration-in-progress-v<from>-to-v<to>` и валидного `app.db.pre-migration-v<from>` (проверенного через `quick_check` и `user_version == from`) существующий бэкап сохраняется; иначе создаётся `.tmp` через SQLite backup API, проверяется (`quick_check` + `user_version == from`) и атомарно переименовывается; перед `onUpgrade` записывается маркер незавершённой миграции.
  4. Открывается `AppDatabase`, выполняется транзакционная `onUpgrade` и контрольный `SELECT 1`. После успеха `DatabaseBootstrap.markMigrationSucceeded(...)` архивирует бэкап с UTC-меткой времени и удаляет маркер.
  5. Сбои `openFailed` (`SQLITE_PERM`, `SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_READONLY*`, `SQLITE_IOERR`, `SQLITE_CANTOPEN`), `corruptedDatabase` (`SQLITE_CORRUPT`, `SQLITE_NOTADB`, провал `quick_check`, невалидный `user_version`), `backupFailed` и `migrationFailed` / `unsupportedSchemaVersion` перехватываются без модификации `app.db`, логируются в `AppLogger` (вместе с `FlutterError.onError` и `PlatformDispatcher.onError`) и выводят `DatabaseFatalErrorApp` (с причиной, путями к БД и логу и подтверждением неизменности файла).

## 5. UX-детали на Flutter Desktop и поставка

* **Диалоги (`DialogActionCubit`):** все диалоги (включая `ColorPickerDialog` для доски, колонки и карточки) блокируют кнопку подтверждения (с индикатором прогресса), `Escape` (`PopScope(canPop: !state.isSubmitting)`) и «Отмена» во время отправки. Вне отправки `Escape` закрывает диалог без сохранения; `Enter` отправляет однострочные формы и вставляет перенос в многострочном описании карточки.
* **Карточки и меню на доске:** карточки занимают всю внутреннюю ширину колонки (`crossAxisAlignment: CrossAxisAlignment.stretch`), располагаются с минимальным вертикальным отступом (`6 px`, сверху `4 px`) и прижимаются к шапке колонки; во время перетаскивания карточки дополнительно активны верхняя и нижняя половины `DragTarget` на соседних карточках без изменения размеров макета. На плитке карточки, в заголовке колонки и в шапке доски/плитке доски доступны единые меню действий (`Переименовать`/`Редактировать`, `Изменить цвет`, `Удалить`).
* **Превью карточки:** под названием на плитке отображается до 2 строк (`maxLines: 2, overflow: TextOverflow.ellipsis`).
* **Десктопная типографика (`AppTheme.light()`):** глобальный `fontFamily: 'GolosText'` с калибровкой Material 3 без мобильной разрядки (`titleMedium` `15/w600/-0.15/1.3` `#181C20`, `bodyLarge` `15/w400/0.0/1.4`, `bodyMedium` `14/w500/-0.1/1.35` `#181C20`, `bodySmall` `12.5/w400/0.0/1.4`, `labelLarge` `13.5/w500/0.0`) и `appBarTheme.titleTextStyle` (`19/w600/-0.2`, `color: #181C20` для стандартных `AppBar`; в `BoardDetailPage` для цветных досок явно передаётся `titleTextStyle.copyWith(color: foreground)`, так как Flutter `AppBar` не применяет `foregroundColor` поверх непустого `appBarTheme.titleTextStyle`); `DesksApp` и `DatabaseFatalErrorApp` используют единую тему `AppTheme.light()`.
* **Прокрутка и DnD:** явные `Scrollbar` по горизонтали для колонок и по вертикали для карточек без конфликта с `Draggable` / `DragTarget` (левая кнопка мыши без long-press).
* **Локальная модель угроз:** учётные записи разделяют профили одного рабочего места ОС; `app.db` не шифруется и не защищает от чтения пользователем с доступом к домашнему каталогу или разблокированному сеансу.
* **Метаданные версии и системный GTK3-канал (`ru.itwk.desks/desktop`):**
  * Версия в диалоге «О программе» и ссылка на документацию (`https://github.com/rozhikhin/desks/blob/main/docs/user/linux-deb/user-guide.md`) заданы в `AppInfo` (`lib/core/config/app_info.dart`), проверяются тестом синхронности с `pubspec.yaml`, а `./tool/build_deb.sh` передаёт `--dart-define=DESKS_APP_VERSION=<VERSION>` в релизную сборку.
  * Открытие HTTPS-ссылки документации в системном браузере (`gtk_show_uri_on_window`), нативный выбор каталога резервных копий (`pickDirectory`, `GtkFileChooserNative` с `GTK_FILE_CHOOSER_ACTION_SELECT_FOLDER`) и нативный выбор файла резервной копии (`pickBackupFile`, `GtkFileChooserNative` с `GTK_FILE_CHOOSER_ACTION_OPEN` и фильтрами `*.db`, `*.sqlite`, `*.sqlite3`, `app.db.pre-*Z`, `app.db.pre-*[0-9]`) реализованы в `linux/runner/desktop_platform_channel.cc` на уже подключённом `gtk+-3.0` без добавления внешних пакетов в `pubspec.yaml`.
* **Резервное копирование и восстановление (`SqliteBackupExecutor`, `SqliteBackupRestorer`, `AppReloadController`):**
  * Единственный критичный файл данных — `app.db`. Копирование выполняется в `Isolate.run(...)` через SQLite Online Backup API с открытием исходного файла в `OpenMode.readOnly` + `PRAGMA busy_timeout = 5000`, проверкой уникального `.tmp` через `PRAGMA quick_check == 'ok'`, ограничением прав `chmod 0600` на файл копии (и `chmod 0700` только для вновь созданного каталога; на non-POSIX ФС ошибка `chmod` логируется как предупреждение и не срывает копирование) и атомарным `rename`.
  * Именование копий изолировано между сборками: `desks-backup-YYYYMMDDTHHMMSSZ.db` (`Release`) и `desks-dev-backup-YYYYMMDDTHHMMSSZ.db` (`Debug`/`Profile`), чтобы очистка по сроку хранения (`retentionDays`) в dev-режиме никогда не затрагивала копии установленного Release-пакета.
  * Восстановление (`SqliteBackupRestorer`) проверяет путь (отклоняя активный `app.db`, симлинки и жёсткие ссылки `dev:inode`), проверяет выбранный файл в `Isolate.run(...)` в режиме `OpenMode.readOnly` + `PRAGMA query_only = ON;` (`quick_check`, `user_version`, обязательные таблицы/колонки Desks для соответствующей версии, включая `color_hex` в `board_lists` и `cards` при `v >= 3`, отсутствие посторонних `TRIGGER`/`VIEW`, `foreign_key_check`), копирует его через SQLite Online Backup API во временный `.tmp` (`chmod 0600`), при необходимости мигрирует копию схемы `v1` или `v2` до `v3` на `.tmp` в фоновом изоляте (`NativeDatabase.createInBackground`), сохраняет защитную копию текущей базы `app.db.pre-restore-<UTC>` (`chmod 0600`, строго через `OpenMode.readOnly` Online Backup или побайтовым копированием `app.db` вместе с sidecar-файлами `-journal`/`-wal`/`-shm` без предварительного `readWrite` открытия), проверяет `FileLock.exclusive` перед удалением sidecar-файлов и атомарным `rename` в `app.db`, а `AppReloadController` (развязанный с feature-слоями через колбэки из `injection.dart`) обеспечивает размонтирование UI, `sl.reset()`, повторный bootstrap + DI + `AuthEvent.started()` (без запуска `runStartupBackupIfEnabled`), уведомление `SnackBar` (включая сообщение об откате) или откат с переходом на `DatabaseFatalErrorApp` (`FatalRestoreCard` не показывается при `DatabaseOpenFailed`).
* **Упаковка `.deb` и CI:** воспроизводимая сборка `./tool/build_deb.sh` (версия из `pubspec.yaml`, динамический `libc6 (>= ...)`, `DEBIAN/postinst` / `postrm`, `.sha256`, опциональный `lintian`) и GitHub Actions `.github/workflows/ci.yml`. Пути установки: `/opt/desks/`, `/usr/bin/desks`, `/usr/share/applications/ru.itwk.desks.desktop`, `/usr/share/icons/hicolor/{scalable,256x256}/apps/ru.itwk.desks.*`.
