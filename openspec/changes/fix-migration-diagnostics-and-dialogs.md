# Укрепление миграций SQLite, диагностики, упаковки и диалогов

Серия исправлений по итогам технического ревью повышает надёжность миграций схемы БД, добавляет локальное ротируемое логирование и диагностику стартовых сбоев, упрощает state-логику диалогов, устраняет EOL-зависимости и автоматизирует сборку `.deb` и CI.

## Контракт

* **Схема БД, индексы и миграции:**
  * Единым источником актуальной версии схемы является `AppDatabase.latestSchemaVersion` (`1`). Таблицы `Boards`, `BoardLists`, `Cards` имеют явные SQL-индексы (`idx_boards_owner_created`, `idx_lists_board_pos`, `idx_cards_list_pos`), покрывающие основные выборки и сортировки.
  * Каждое открытие БД включает `PRAGMA foreign_keys = ON;` и `PRAGMA busy_timeout = 5000;` в `beforeOpen`.
  * Эталонный снимок схемы хранится в `drift_schemas/drift_schema_v1.json`; тест `SchemaVerifier` проверяет `onCreate` и миграции против эталона.
  * Существующая непустая `app.db` с `PRAGMA user_version <= 0` отклоняется в `DatabaseBootstrap` как `corruptedDatabase`.
* **Crash-safe жизненный цикл pre-migration backup (`DatabaseBootstrap`):**
  * Если `0 < user_version < targetSchemaVersion`, до запуска миграции создаётся или переиспользуется резервная копия `app.db.pre-migration-v<from>` (валидность существующей копии проверяется по наличию активного маркера `app.db.migration-in-progress-v<from>-to-v<to>`, `PRAGMA quick_check` и `user_version == from`).
  * Временный файл `.tmp` проходит проверку `PRAGMA quick_check` и `user_version == from` до атомарного переименования.
  * Маркер незавершённой миграции записывается до передачи управления Drift `onUpgrade`; перехват в `_migrationFailure` ловит `on Object`.
  * После успешного открытия `AppDatabase` и контрольного запроса `SELECT 1` вызывается `DatabaseBootstrap.markMigrationSucceeded(...)`, который архивирует `app.db.pre-migration-v<from>` в `app.db.pre-migration-v<from>-<timestamp>` (UTC) и удаляет маркер.
* **Логирование и диагностика стартовых сбоев:**
  * `AppLogger` пишет ротируемые логи в `$XDG_STATE_HOME/<appId>/desks.log` (по умолчанию `~/.local/state/ru.itwk.desks/desks.log` или `.dev`, до 2 файлов по 1 МБ) без сторонних зависимостей, редактирует email/bearer/PBKDF2-хеши и перехватывает необработанные ошибки `FlutterError.onError` и `PlatformDispatcher.onError`, а также сбои bootstrap и репозиториев.
  * `DatabaseFatalErrorApp` выводит понятное описание причины отказа, путь к `app.db`, путь к журналу, тип сбоя и подтверждение, что файл базы не изменён.
* **Диалоги и Presentation-слой (`DialogActionCubit`):**
  * Все 7 диалогов досок/колонок/карточек используют локальный `DialogActionCubit`, что убирает оркестрацию диалогов и nonce-поля из `BoardsBloc` и `BoardDetailBloc`.
  * Во время активной отправки (`state.isSubmitting`) закрытие диалога через `Escape`/кнопку назад и кнопку «Отмена» блокируется (`PopScope(canPop: !state.isSubmitting)`), чтобы фоновая запись не теряла обратную связь об ошибке. Пока отправка не идёт, `Escape` по-прежнему закрывает диалог без сохранения.
  * `BoardDetailPage` проверяет параметр маршрута `boardId` через `UniqueId.fromUniqueString`; при невалидном `boardId` экран возвращает на `/boards`.
  * Палитра досок вынесена в `board_palette.dart` с безопасным fallback по неизвестному hex.
* **Безопасность, Linux runner, зависимости и сборка:**
  * `SqliteAuthRepository.login` выполняет фиктивную проверку PBKDF2 при отсутствии пользователя для выравнивания времени ответа.
  * Linux-раннер (`my_application.cc`) игнорирует повторную активацию до `first-frame` и вызывает `gtk_window_present` сразу после первого кадра, если активация поступила раньше.
  * Удалена EOL-зависимость `sqlite3_flutter_libs` (`sqlite3` ≥ 3.x поставляет `libsqlite3.so` через Native Assets hook Flutter ≥ 3.50.0) и лишний системный пакет `libjsoncpp-dev`.
  * Добавлен скрипт `tool/build_deb.sh` (версия из `pubspec.yaml`, динамический `libc6 (>= ...)`, `DEBIAN/postinst`/`postrm`, `.sha256`, опциональный `lintian`) и workflow `.github/workflows/ci.yml`.

## Влияние на файлы и тесты

* `openspec/project.md`, `.cursor/rules/project.mdc`, `desks_flutter.md`, `linux/packaging/deb.md`, `README.md`, `CHANGELOG.md`.
* `pubspec.yaml`, `.github/workflows/ci.yml`, `tool/build_deb.sh`, `linux/runner/my_application.cc`.
* `lib/core/database/{tables,app_database,database_bootstrap,database_fatal_error_app}.dart`, `lib/core/logging/app_logger.dart`, `lib/core/di/injection.dart`, `lib/main.dart`, `drift_schemas/drift_schema_v1.json`.
* `lib/features/auth/infrastructure/sqlite_auth_repository.dart`.
* `lib/features/kanban/presentation/{board_palette,kanban_failure_mapper}.dart`, `cubit/dialog_action_cubit.dart`, `bloc/{boards_*,board_detail_*}.dart`, `pages/{boards_page,board_detail_page}.dart`, `widgets/*_dialog.dart`.
* Соответствующие unit-, widget- и schema-migration тесты в `test/` и `integration_test/app_test.dart`.
