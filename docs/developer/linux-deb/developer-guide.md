# Desks — Руководство разработчика

**Платформа:** Linux Desktop (`.deb` — Ubuntu 22.04 / 24.04 LTS, `x64`, Flutter Linux)  
**Актуальная версия приложения:** `1.7.0+11` (схема БД: `schemaVersion = 6`)  
**SDK:** Flutter `>=3.50.0 <4.0.0`, Dart `^3.14.0`

---

## 1. Обзор проекта и инженерная методология

**Desks** — локальный офлайн-канбан с личными учётными записями, локальной базой SQLite (`drift`) и хранением сессии в системном GNOME Keyring (`flutter_secure_storage`). Проект построен на четырёх взаимосвязанных инженерных принципах:

1. **SDD (Specification-Driven Development / OpenSpec):** спецификации в `openspec/` являются единственным источником правды (**SSOT**) для продуктовых правил, границ MVP, валидации, математики позиций, контрактов операций, схемы данных и точных русских строк интерфейса. При любом расхождении кода и документации приоритет имеет `openspec/`.
2. **DDD (Domain-Driven Design):** разделение на ограниченные контексты (`core`, `auth`, `kanban`, `settings`) и четыре слоя (`domain`, `application`, `infrastructure`, `presentation`) с инверсией зависимостей к чистому домену.
3. **TDD (Test-Driven Development):** цикл *Red → Green → Refactor*; каждый сценарий `Given/When/Then` из `openspec/specs/` покрыт тестами со ссылкой на соответствующий `Requirement` / `Scenario`.
4. **Style Guide (Effective Dart):** строгий статический анализ (`very_good_analysis` + `strict-casts`, `strict-inference`, `strict-raw-types`), единое форматирование (`dart format --line-length 80`) и только пакетные импорты (`package:desks/...`).

![Архитектура Desks: OpenSpec (SSOT) и 4-слойный DDD](../../assets/diagrams/architecture-ddd.png)

### Многоплатформенная модель спецификаций и документации

Проектная документация и спецификации разделены так, чтобы продуктовое ядро оставалось общим, а особенности конкретной ОС и дистрибутива изолировались по платформам:

* **Продуктовое ядро (`openspec/project.md`, `openspec/specs/`, `openspec/fixtures/`):** платформо-независимые правила, Use Cases, логическая схема данных и машинно-читаемые JSON-фикстуры (`validation_vectors.json`, `ordering_vectors.json`).
* **Профили платформ (`openspec/platforms/`):**
  * `openspec/platforms/linux_flutter.md` — **действующая реализация** (Ubuntu Desktop `x64`, Flutter, SQLite/Drift, GNOME Keyring, `.deb`).
  * `openspec/platforms/web_symfony.md` — целевой веб-профиль (PHP Symfony / Doctrine / PostgreSQL / Turbo).
* **Пользовательская и разработческая документация (`docs/`):** организована по каталогам платформ (`docs/user/<platform>/`, `docs/developer/<platform>/`, `docs/screenshots/<platform>/`) и поддерживается одновременно в **`.md`** и **`.pdf`**. На текущем этапе активна платформа **`linux-deb`**.

---

## 2. Настройка окружения разработки (Linux / Ubuntu)

### Системные зависимости Ubuntu

Помимо установленного **Flutter SDK (`>=3.50.0 <4.0.0`)** с поддержкой Linux Desktop, установите системные пакеты для компиляции, `libsecret`, D-Bus single-instance, интеграционных тестов и сборки `.deb`:

```bash
sudo apt-get update
sudo apt-get install -y \
  binutils \
  clang \
  cmake \
  dbus-x11 \
  dpkg \
  libgtk-3-dev \
  liblzma-dev \
  libsecret-1-dev \
  libstdc++-12-dev \
  ninja-build \
  pkg-config \
  xvfb
```

Для пересборки PDF-документации и диаграмм используются стандартные компоненты Ubuntu Desktop (`python3`, `libcairo2`, `libpangocairo-1.0-0`, шрифты `fonts-noto-core` / `fonts-noto-mono`). Для перегенерации растровой иконки из SVG требуются `gir1.2-gdkpixbuf-2.0` и `librsvg2-common`.

### Установка Dart-зависимостей и запуск

```bash
flutter pub get
flutter run -d linux
```

### Изоляция режимов `Debug`/`Profile` и `Release`

Чтобы локальная разработка не затрагивала реальные данные установленного `.deb`-пакета, `linux/CMakeLists.txt`, `SecureSessionStorage` и `AppLogger` жёстко разделяют идентификаторы и пути по режиму сборки:

| Параметр | `Debug` / `Profile` (разработка) | `Release` (установленный `.deb`) |
| --- | --- | --- |
| `APPLICATION_ID` (GTK / D-Bus) | `ru.itwk.desks.dev` | `ru.itwk.desks` |
| База данных SQLite | `~/.local/share/ru.itwk.desks.dev/app.db` | `~/.local/share/ru.itwk.desks/app.db` |
| Ключ сессии GNOME Keyring | `current_user_id.dev` | `current_user_id` |
| Ротируемый лог (`AppLogger`) | `$XDG_STATE_HOME/ru.itwk.desks.dev/desks.log` | `$XDG_STATE_HOME/ru.itwk.desks/desks.log` |
| Префикс файлов резервных копий | `desks-dev-backup-<UTC>.db` | `desks-backup-<UTC>.db` |

---

## 3. Структура проекта и архитектура DDD

### Дерево каталогов репозитория

```text
.
├── AGENTS.md / CLAUDE.md       # Правила для ИИ-агентов (синхронизация документации)
├── .cursor/rules/project.mdc   # Правила Cursor (SDD/DDD/TDD и документация)
├── .github/workflows/ci.yml    # CI-конвейер (Ubuntu 24.04)
├── openspec/                   # SSOT: specs/, fixtures/, platforms/, changes/, tasks.md
├── docs/                       # Многоплатформенная документация (.md и .pdf)
│   ├── README.md               # Индекс документации и матрица платформ
│   ├── assets/diagrams/        # Сгенерированные диаграммы архитектуры и БД
│   ├── screenshots/linux-deb/  # Реальные скриншоты Flutter UI (Linux .deb)
│   ├── user/linux-deb/         # Руководство пользователя (.md и .pdf)
│   └── developer/linux-deb/    # Руководство разработчика (.md и .pdf)
├── drift_schemas/              # Эталонные снимки схемы БД (drift_schema_v1.json .. v6.json)
├── assets/
│   └── fonts/                  # GolosText-{Regular,Medium,SemiBold,Bold}.ttf (static) + OFL-GolosText.txt
├── lib/
│   ├── main.dart               # buildRootApp(): bootstrap -> БД -> DI -> Auth + startup backup (+ restore на fatal screen)
│   ├── app.dart                # DesksApp (AppReloadHost, Providers, AuthBloc, MaterialApp.router)
│   ├── core/
│   │   ├── config/             # AppInfo (версия из pubspec.yaml, GitHub URL документации)
│   │   ├── database/           # AppDatabase (v6), tables, DatabaseBootstrap, AppReloadController, FatalErrorApp
│   │   ├── di/                 # injection.dart (ручная регистрация GetIt)
│   │   ├── domain/             # UniqueId, ValueObject, Failure, ValueFailure
│   │   ├── logging/            # AppLogger (ротация и редактирование секретов)
│   │   ├── platform/           # IExternalUrlLauncher, IDirectoryPicker, IBackupFilePicker, GTK3 MethodChannel
│   │   ├── router/             # createAppRouter() (GoRouter + редиректы AuthBloc + /boards/today)
│   │   ├── streams/            # watchPairedStreams (синхронизация двух потоков для BLoC)
│   │   └── theme/              # AppTheme.light() (Material 3, встроенный шрифт GolosText, десктопная типографика)
│   └── features/
│       ├── auth/               # domain / application / infrastructure / presentation
│       ├── kanban/             # domain / application / infrastructure / presentation (в т.ч. «Сегодня»)
│       └── settings/           # domain / application / infrastructure / presentation (UserPreferences, бэкап, восстановление, меню)
├── linux/                      # GTK/C++ раннер (single-instance, desktop_platform_channel) и icons/
├── test/                       # Unit-, widget-, DB-, migration- и fixture-тесты
├── integration_test/           # E2E-тесты на Linux
└── tool/                       # build_deb.sh, build_docs.sh, build_docs_pdf.py,
                                # cairo_pango.py, generate_diagrams.py, screenshots
```

### Слои DDD и правила зависимостей

1. **`domain/` (чистый Dart):** запрещены импорты `package:flutter/...`, `dart:io` и `drift`. Разрешены `fpdart` и `freezed`.
   * **Value Objects:** `UniqueId`, `EmailAddress`, `Password`, `BoardTitle`, `ListTitle`, `CardTitle`, `CardDescription`, `ChecklistItemTitle` (`trim`, `1..200`), `BoardColor`, `Position` (`isFinite && > 0`), `BackupDirectoryPath` (абсолютный путь Linux `1..4096`), `BackupFilePath` (`1..4096`), `RetentionDays` (`1..3650`, default `30`).
   * **Сущности и политики:** `User`, `Board`, `BoardList`, `KanbanCard` (со списком `ChecklistItem` и производным `ChecklistProgress`), `ChecklistItem`, `ChecklistItemDraft`, `ChecklistProgress`, `BoardDetail`, `BoardWithLists`, `TodayBoard`, `TodayBoardColumn`, `UserPreferences`, `BackupSettings`, `BackupResult`, `RestoreResult`, `PositionCalculator`, `TodayBoardRules`, `BackupFilenamePolicy`.
   * **Порты и ошибки:** `IAuthRepository`, `IKanbanRepository`, `IUserPreferencesRepository`, `IBackupSettingsRepository`, `IBackupExecutor`, `IBackupRestorer` (включая `UnconfiguredBackupRestorer`), `AuthFailure`, `KanbanFailure`, `SettingsFailure`, `BackupFailure`.
2. **`application/` (связные сервисы, без импортов `infrastructure/`):**
   * `AuthService` — `register`, `login`, `getCurrentUser`, `logout`, `dispose`, broadcast-поток `sessionChanges`, сериализация операций с сессией.
   * `BoardsService` — `watchBoards`, `createBoard`, `renameBoard`, `updateBoardColor`, `deleteBoard`, `reorderBoards` (только реальные доски).
   * `BoardDetailService` — `watchBoard`, `listBoardsWithLists`, `createList`, `renameList`, `updateListColor`, `deleteList`, `reorderLists`, `createCard` (включая опциональный список черновых пунктов `ChecklistItemInput` в одной SQLite-транзакции), `updateCard`, `updateCardColor`, `deleteCard`, `moveCard`, `moveCardToBoard`, `copyCard` (клонирует пункты чек-листа в одной транзакции), `addChecklistItem`, `toggleChecklistItem`, `updateChecklistItemTitle`, `deleteChecklistItem`, `reorderChecklistItems`.
   * `TodayBoardService` — `watchTodayBoard` (реактивная read-only проекция карточек «В работе» по реальным доскам владельца, включая `checklistItems` / `checklistProgress`).
   * `UserPreferencesService` — `watchPreferences`, `setShowTodayBoard`.
   * `BackupService` — `loadSettings`, `saveSettings`, `runManualBackup`, `runStartupBackupIfEnabled`, `validateRestoreFilePath`, `restoreFromBackup`, `statusStream` (`BackupRunStatus`), взаимное исключение операций (`isRunning` / `isRestoring`), `dispose`.
3. **`infrastructure/`:** `AppDatabase`, `DatabaseBootstrap`, `AppReloadController` (независим от feature-модулей: принимает колбэки из `createAppReloadController` в `injection.dart`), `UsersDao`, `KanbanDao` (`watchBoardSnapshot` и `watchTodaySnapshot` включают `cardChecklistItems` в `readsFrom` и пакетно загружают пункты через чанкованный `findChecklistItemsByCardIds`), `SettingsDao`, `PasswordHasher`, `SecureSessionStorage`, `SqliteAuthRepository`, `SqliteKanbanRepository`, `SqliteUserPreferencesRepository`, `SqliteBackupSettingsRepository`, `SqliteBackupExecutor` (SQLite Online Backup API + `PRAGMA quick_check` + retention cleanup в `Isolate.run`), `SqliteBackupRestorer` (проверка схемы/триггеров/FK и жёстких ссылок `dev:inode` в `Isolate.run`, фоновая миграция `v1..v5 → v6` через `NativeDatabase.createInBackground`, защитная копия `pre-restore` строго в `readOnly` или побайтово с sidecar-файлами, блокировка `FileLock.exclusive` и атомарный swap с откатом), `MethodChannelDesktopPlatform`. Все исключения SQLite, ФС и `libsecret` перехватываются и переводятся в типизированные `Failure`.
4. **`presentation/`:**
   * `AuthBloc`, `LoginFormCubit`, `RegisterFormCubit`.
   * `BoardsBloc` (`sequential()` + `watchPairedStreams` с `UserPreferencesService`), `BoardDetailBloc` (`sequential()`), `CardChecklistCubit` (локальный черновик `CardChecklistCubit.draft()` в `CreateCardDialog` и мгновенное автосохранение + DnD-перестановка `reorderItem` в `EditCardDialog`), `CardChecklistSection` (общая компактная секция чек-листа со стабильным деревом строк, ручками DnD `Icons.drag_indicator` слева от чекбокса и минимальным шагом строк), `CardFormDialogScaffold` (общий каркас `CreateCardDialog` / `EditCardDialog` с `Scrollbar`, вертикальной автопрокруткой длинных чек-листов при DnD и закреплённым баннером ошибок карточки над кнопками действий), `TodayBoardBloc` (`watchPairedStreams`), `TodayBoardPage` (выводит `SettingsFailure` без молчаливого редиректа), `TodayBoardColumns`, `CardChecklistBadge`, `ChecklistProgressHeader`, `CreateCardDialog`, `EditCardDialog`, `CardPreviewDialog` (read-only чек-лист на «Сегодня» с компактными строками), `cardDialogMaxWidth` (`<= 50%` ширины экрана при `>= 640 px` + автоперенос слов в полях и строках чек-листа), `DialogActionCubit`, `ColorPickerDialog`, `CardTransferDialog`.
   * `UserPreferencesCubit`, `BackupSettingsCubit`, `SettingsPage`, `RestoreConfirmDialog`, `FatalRestoreCard`, `AppMenuButton`, `AboutAppDialog`, `DesksApp` (`AppReloadHost`), `DatabaseFatalErrorApp` (с опциональным `restoreSectionBuilder` без циклических импортов).
   * `GoRouter` (`lib/core/router/app_router.dart`): маршруты `/splash`, `/login`, `/register`, `/boards`, `/boards/today` (строго перед `/boards/:boardId`), `/boards/:boardId`, `/settings` (защищённый) с валидацией UUID `boardId` и fallback неизвестных путей.
   * Мапперы `auth_failure_mapper.dart`, `kanban_failure_mapper.dart`, `settings_failure_mapper.dart` и `backup_failure_mapper.dart`: переводят `Failure` 1-в-1 в русские строки из `openspec/specs/`. UI **никогда** не парсит тексты исключений, не ставит `TextField.maxLength` и не выполняет побочных эффектов в `build()`.

### Дисциплина зависимостей (`pubspec.yaml`)

| Назначение | Одобренные пакеты |
| --- | --- |
| State management | `flutter_bloc`, `bloc_concurrency` (`sequential()`) |
| База данных | `drift`, `sqlite3` (Native Assets hook поставляет `libsqlite3.so`), `path_provider`, `path` |
| Функциональные типы и модели | `fpdart`, `freezed_annotation`, `freezed` |
| DI и навигация | `get_it` (ручная регистрация в `lib/core/di/injection.dart`), `go_router` |
| Безопасность и ID | `cryptography`, `flutter_secure_storage`, `uuid` |
| Локализация и качество | `flutter_localizations` (SDK, `Locale('ru')`), `very_good_analysis`, `mocktail`, `bloc_test`, `integration_test` |

> **Запрещённые пакеты:** `json_serializable`, `injectable`, устаревший EOL-пакет `sqlite3_flutter_libs`, сетевые пакеты шрифтов вроде `google_fonts` (статические TTF-файлы **Golos Text** встраиваются локально в `assets/fonts/`), а также несогласованные сторонние зависимости без предварительного обоснования.

---

## 4. База данных, `DatabaseBootstrap` и миграции

### Логическая и физическая схема (`schemaVersion = 6`)

![ER-диаграмма модели данных Desks](../../assets/diagrams/data-model-er.png)

Ключевые инварианты SQLite (`lib/core/database/app_database.dart` и `tables.dart`):

* В `beforeOpen` при каждом открытии выполняются `PRAGMA foreign_keys = ON;` и `PRAGMA busy_timeout = 5000;`.
* Каскадное удаление `ON DELETE CASCADE` на всех внешних ключах (`boards.owner_id`, `board_lists.board_id`, `cards.list_id`, `card_checklist_items.card_id`).
* Регистронезависимая уникальность email обеспечивается `UNIQUE COLLATE NOCASE`.
* Ограничения `UNIQUE` на `position` намеренно нет — детерминированный порядок гарантирует тай-брейк `id ASC`.
* Синглтон-таблица `backup_settings` (`CHECK (id = 1)`, `CHECK (retention_days >= 1 AND retention_days <= 3650)`) добавлена транзакционной миграцией `v1 → v2` без изменения пользовательских таблиц.
* Транзакционная миграция `v2 → v3` добавила опциональную колонку `color_hex TEXT NULL` с `CHECK (color_hex IS NULL OR color_hex IN (...))` в таблицы `board_lists` и `cards` (`ALTER TABLE ... ADD COLUMN`) без потери данных.
* Транзакционная миграция `v3 → v4` добавила колонку `position REAL NOT NULL` (`position > 0`, схема `DEFAULT 1024.0` для совместимости с `ALTER TABLE ... ADD COLUMN`) и покрывающий индекс `idx_boards_owner_pos ON boards(owner_id, position, id)` в таблицу `boards`, одним запросом `UPDATE ... FROM` с `ROW_NUMBER()` проставив существующим доскам каждого пользователя позиции `1024.0, 2048.0, ...` в каноническом порядке `created_at DESC, id ASC`, и удалила устаревший индекс `idx_boards_owner_created`.
* Транзакционная миграция `v4 → v5` добавила таблицу персональных настроек рабочего пространства `user_settings(user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, show_today_board INTEGER NOT NULL DEFAULT 0 CHECK (show_today_board IN (0, 1)))` без изменения существующих таблиц.
* Транзакционная миграция `v5 → v6` добавила таблицу пунктов чек-листов карточек `card_checklist_items(id TEXT PRIMARY KEY, card_id TEXT NOT NULL REFERENCES cards(id) ON DELETE CASCADE, title TEXT NOT NULL, is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)), position REAL NOT NULL CHECK (position > 0))` и покрывающий индекс `idx_checklist_items_card_pos ON card_checklist_items(card_id, position, id)` без изменения существующих таблиц. Все операции с пунктами проверяют цепочку владения `ownerId → boardId → cardId` (и `itemId`) внутри одной SQLite-транзакции (защита от IDOR).
* Виртуальная доска **«Сегодня»** не хранится в отдельной таблице: `TodayBoardService.watchTodayBoard(ownerId)` / `SqliteKanbanRepository.watchTodayBoard` строят реактивную проекцию поверх `boards`, `board_lists`, `cards` и `card_checklist_items` текущего владельца. В `KanbanDao.watchTodaySnapshot` предварительно отбираются колонки владельца по `TodayBoardRules.isInProgressListTitle` (точное регистронезависимое сопоставление кириллицы после `trim()`), затем загружаются их карточки (`findCardsByListIds`) и пункты чек-листов (`findChecklistItemsByCardIds`, чанки по 500 UUID), а в `readsFrom` включены все 4 таблицы. При сбое чтения `user_settings` UI на `/boards` и `/boards/today` отображает `SettingsFailure.databaseFailure` без молчаливого редиректа с `/boards/today`.
* Единый источник версии схемы — `AppDatabase.latestSchemaVersion` (`6`). Эталонные снимки хранятся в `drift_schemas/drift_schema_v1.json` … `drift_schemas/drift_schema_v6.json`.

### Жизненный цикл запуска (`buildRootApp` и `DatabaseBootstrap`)

Инициализация БД в `lib/main.dart` и `lib/core/database/database_bootstrap.dart` выполняется **строго до монтирования `GoRouter` и регистрации DI**:

1. **Проверка и crash-recovery существующей `app.db`:** проверяется `lengthSync() > 0`; файл открывается в `OpenMode.readWrite` (что позволяет SQLite откатить горячий `-journal` или восстановить WAL/`-shm`), выполняется `PRAGMA quick_check`, затем соединение сразу переводится в `PRAGMA query_only = ON`.
2. **Классификация сбоев:** системные ошибки и блокировки (`SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_CANTOPEN`, `SQLITE_READONLY*`, `SQLITE_PERM`, `SQLITE_IOERR`) возвращаются как `openFailed`; повреждение страниц, пустой файл и `user_version <= 0` — как `corruptedDatabase`; версия выше текущей — как `unsupportedSchemaVersion`.
3. **Атомарный pre-migration backup (`0 < user_version < targetSchemaVersion`):**
   * Если уже существует валидный `app.db.pre-migration-v<from>` (при активном маркере `app.db.migration-in-progress-v<from>-to-v<to>` и прохождении `quick_check` + `user_version == from`), он **не перезаписывается**.
   * Иначе через SQLite Backup API создаётся `app.db.pre-migration-v<from>.tmp`, проверяется (`quick_check` + `user_version == from`) и атомарно переименовывается; затем записывается файл-маркер незавершённой миграции.
4. **Открытие `AppDatabase` и миграция:** открывается Drift, запускается транзакционная `onUpgrade`, выполняется контрольный `SELECT 1`. После успеха `markMigrationSucceeded(...)` архивирует backup в `app.db.pre-migration-v<from>-<UTC-timestamp>` и удаляет маркер.
5. **Безопасная обработка любых исключений:** `buildRootApp()` перехватывает `on Object`, аккуратно откатывает частично настроенный `GetIt` и закрывает БД, логирует ошибку в `AppLogger` и возвращает `DatabaseFatalErrorApp`. **Автоматическое удаление или пересоздание `app.db` строго запрещено.**

### Как безопасно добавить новую миграцию БД (`vN → vN+1`)

1. Оформите изменение контракта в `openspec/changes/`, обновите `openspec/specs/data_model.md` и таблицы Drift (`lib/core/database/tables.dart`).
2. Увеличьте `AppDatabase.latestSchemaVersion` и реализуйте шаг в `MigrationStrategy.onUpgrade`.
3. Перегенерируйте код Drift и снимите новый эталонный снимок схемы:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
   dart run drift_dev schema generate drift_schemas/ test/core/database/generated_migrations/
   ```
4. Добавьте тесты `SchemaVerifier` в `test/core/database/schema_migration_test.dart` и файловый тест pre-migration backup / rollback в `test/core/database/database_bootstrap_test.dart`.
5. Обязательно задокументируйте изменение `schemaVersion` в `CHANGELOG.md`, `docs/user/linux-deb/user-guide.md` и `docs/developer/linux-deb/developer-guide.md` (и пересоберите `.pdf`).

---

## 5. Ключевые подсистемы: Ordering/DnD, безопасность и Linux Runner

### Алгоритм позиций (`PositionCalculator`) и транзакции DnD

Контракт задан в `openspec/specs/kanban/ordering.md` и верифицируется кросс-стековой фикстурой `openspec/fixtures/ordering_vectors.json`:

* **Инвариант:** `position` — конечное 64-битное число IEEE-754 строго больше нуля (`isFinite && position > 0`).
* **Формулы расчёта** (по упорядоченным соседям контейнера **без перемещаемого элемента**):
  * Пустой контейнер → `1024.0`.
  * В конец → `last + 1024.0`.
  * В начало → `first / 2.0`.
  * Между соседями → `(left + right) / 2.0`.
* **Перенумерация:** если кандидат не конечен, `<= 0` или расстояние до левого/правого соседа `< 0.001` (в частности, при вставке в начало, когда `first < 0.002`), в **той же SQLite-транзакции** все элементы контейнера (кроме перемещаемого) перенумеровываются с шагом `1024.0` (`1024.0, 2048.0, 3072.0, ...`) в порядке `position ASC, id ASC`, после чего позиция перемещаемого элемента пересчитывается по новой сетке.
* **Транзакционность и очередь:** `reorderBoards`, `reorderLists`, `moveCard` и `reorderChecklistItems` принимают целочисленный `targetIndex` (никогда не предвычисленный `position` из UI); `createCard` (при непустом `checklistItems` — шагом `1024.0, 2048.0, ...` в одной транзакции с созданием карточки), `moveCardToBoard`, `copyCard` и `addChecklistItem` также вычисляют позиции внутри SQLite-транзакции. В `BoardsBloc` и `BoardDetailBloc` события перестановки обрабатываются трансформером `sequential()`, а в `CardChecklistCubit` операции чек-листа (включая `reorderItem`) сериализуются через `isMutating`, синхронизируются с потоком `watchBoard` / `CardPreviewDialog` и выполняют откат при `databaseFailure`; для длинных чек-листов в `CardFormDialogScaffold` работает вертикальная автопрокрутка у краёв области прокрутки во время перетаскивания.
* **Единая матрица владения:** чужая/отсутствующая доска → `boardNotFound`; колонка другой доски → `listNotFound`; карточка другой доски → `cardNotFound`; пункт чек-листа другой карточки/доски → `checklistItemNotFound`.

### Аутентификация, криптография и сессии

* **`PasswordHasher` (`lib/features/auth/infrastructure/password_hasher.dart`):** PBKDF2-HMAC-SHA256, `100 000` итераций, соль 16 байт (`Random.secure()`), хеш 32 байта; формат `pbkdf2_sha256$100000$<salt_b64>$<hash_b64>`. Выполняется в `Isolate.run(...)`; сравнение за постоянное время; строки с числом итераций `< 1` или `> 1 000 000` отклоняются до запуска изолята.
* **Защита от timing-атаки:** `SqliteAuthRepository.login` при отсутствии email всё равно выполняет PBKDF2-проверку против `_dummyPasswordHash`.
* **Маскирование секретов:** `Password` заменяет `failedValue` на `'***'` и скрывает значение в `toString()`; `LoginFormState` / `RegisterFormState` скрывают пароли в `toString()`; `AppLogger` редактирует `pbkdf2_sha256$...` и поля `password` / `passwordHash` / `confirmPassword`.
* **GNOME Keyring (`SecureSessionStorage`):** используется `flutter_secure_storage` (`libsecret`). Фолбэк в открытый файл категорически запрещён. Операции сессии сериализованы в `AuthService`, а события доставляются в `AuthBloc` через `sessionChanges` (даже если экран формы уже закрыт во время хеширования).

### Резервное копирование и восстановление БД (`SqliteBackupExecutor`, `SqliteBackupRestorer`, `AppReloadController`)

* **Критичные файлы:** единственный критичный файл — `app.db` (содержит `users`, `boards`, `board_lists`, `cards`, `card_checklist_items`, `backup_settings`, `user_settings`). Ключ GNOME Keyring в файл не выгружается; логи `desks.log*` и служебные снимки `pre-migration-v*` / `pre-restore-*` не копируются.
* **Безопасность, права и изоляция:** `SqliteBackupExecutor` выполняется в `Isolate.run(...)`, открывает исходный `app.db` в `OpenMode.readOnly` с `PRAGMA busy_timeout = 5000`, создаёт уникальный временный файл `<target>.<pid>.<nonce>.tmp` (`exclusive: true`) и ограничивает его правами `0600` до записи данных, копирует через `source.backup(dest)`, проверяет `.tmp` через `PRAGMA quick_check == 'ok'` и атомарно переименовывает его в `<prefix>-YYYYMMDDTHHMMSSZ.db` (`desks-backup` в Release, `desks-dev-backup` в Debug/Profile). Вновь создаваемые каталоги резервных копий получают права `0700` (права уже существующих каталогов не меняются); на non-POSIX ФС (FAT32/exFAT/NTFS) сбой `chmod` логируется предупреждением без прерывания бэкапа. Ошибки `FileSystemException` классифицируются по `osError.errorCode` (`EPERM`/`ENOENT`/`EACCES`/`ENOTDIR`/`EROFS` → `directoryNotAccessible`, прочие, например `ENOSPC`, → `backupFailed`).
* **Политика хранения (`BackupFilenamePolicy`):** удаление устаревших копий (`timestamp < nowUtc - retentionDays`) выполняется строго **после** успешного создания новой копии и затрагивает только файлы своего префикса; при сбое копирования старые копии не трогаются, а `.tmp`-артефакты удаляются.
* **Синхронизация, главный переключатель и строгий ручной запуск:** в `BackupService` перечисление `_ActiveOperation` (`none` / `backup` / `restore`) выставляется синхронно до первого `await` (и снимается в `finally`), исключая гонку между `runStartupBackupIfEnabled()`, `runManualBackup()` и `restoreFromBackup()`. При `isEnabled == false` поля и кнопка ручного бэкапа отключены в UI, а `BackupService` блокирует и ручной (`BackupFailure.backupDisabled`), и стартовый (`Right(None())`) запуск. Кнопка **«Создать резервную копию сейчас»** работает строго по уже сохранённым настройкам: пока `BackupSettingsState.hasUnsavedChanges == true`, кнопка отключена, а `BackupSettingsCubit.runManualBackup()` не выполняет неявного сохранения. При `isEnabled && backupOnStartup` `main.dart` запускает `unawaited(sl<BackupService>().runStartupBackupIfEnabled())` после успешного открытия БД и регистрации DI.
* **Восстановление БД (`SqliteBackupRestorer` и `AppReloadController`):** раздел восстановления на `/settings` доступен при любом состоянии главного чекбокса (и дополнительно встроен в `DatabaseFatalErrorApp` через `FatalRestoreCard`, за исключением `DatabaseOpenFailed` при блокировке файла). В `Isolate.run(...)` проверяется канонизированный путь (отклоняется активный `app.db`, симлинки и жёсткие ссылки `dev:inode`), файл открывается в `OpenMode.readOnly` с `PRAGMA query_only = ON`, проверяются `PRAGMA quick_check`, `PRAGMA user_version` (`1..latestSchemaVersion`), структура таблиц/колонок Desks (включая `boards.position` при `v >= 4`, `user_settings` при `v >= 5` и `card_checklist_items` при `v >= 6`), отсутствие посторонних `TRIGGER` / `VIEW` и `PRAGMA foreign_key_check`, после чего снимок копируется через SQLite Online Backup API в `$dbPath.restore.<pid>.<nonce>.tmp` (`0600`). Копии схем `v1`–`v5` предварительно мигрируют до `v6` на `.tmp`-файле через `NativeDatabase.createInBackground`. Перед подменой текущая `app.db` сохраняется в `app.db.pre-restore-<UTC>` (`0600`): через `OpenMode.readOnly` Online Backup API для валидной БД без горячего журнала или побайтово вместе с sidecar-файлами (`-journal`, `-wal`, `-shm`) для повреждённой/пустой БД или базы с горячим журналом (`readWrite` к повреждённому файлу не применяется). Затем `AppReloadController` размонтирует дерево `DesksApp` с экраном прогресса, вызывает `sl.reset()` (переживая его без `dispose`), берёт `FileLock.exclusive` на существующий `app.db`, удаляет старые sidecars (`-journal`, `-wal`, `-shm`, `migration-in-progress-*`), атомарно переименовывает `.tmp` в `app.db`, запускает `DatabaseBootstrap.prepare` и колбэки регистрации DI и инициирует только `AuthEvent.started()` (строго без `runStartupBackupIfEnabled()`). При сбое автоматически откатывает `app.db` (и sidecars, либо удаляет подменённый файл при отсутствии исходного) и показывает `SnackBar` с ошибкой на перемонтированном UI или переводит в `DatabaseFatalErrorApp` с сохранением `logPath` и `FatalRestoreCard`.

### Linux GTK Runner, нативный канал и диагностическое логирование

* **Один экземпляр (`linux/runner/my_application.cc`):** `GtkApplication` создаётся без `G_APPLICATION_NON_UNIQUE`. Повторный запуск переводит фокус на существующее окно через `gtk_window_present` (с отложенным показом `present_after_first_frame`, если активация пришла до сигнала `first-frame`) и защищён от `argc == 0`.
* **Нативный GTK3-канал (`linux/runner/desktop_platform_channel.{h,cc}`, `ru.itwk.desks/desktop`):** реализует `openUrl` (`gtk_show_uri_on_window`, строго для `https://`), неблокирующий `pickDirectory` (`GtkFileChooserNative` с `GTK_FILE_CHOOSER_ACTION_SELECT_FOLDER`) и `pickBackupFile` (`GtkFileChooserNative` с `GTK_FILE_CHOOSER_ACTION_OPEN` и фильтрами `*.db`, `*.sqlite`, `*.sqlite3`, `app.db.pre-*Z`, `app.db.pre-*[0-9]`, отсекающими `.tmp` и sidecars) на уже подключённом `gtk+-3.0` без добавления сторонних Dart-пакетов.
* **Окно, версия и иконка:** стартовый размер `1280×720`, заголовок «Доски», `g_set_prgname(APPLICATION_ID)`, `gtk_window_set_icon_name(window, APPLICATION_ID)`. Версия в `AppInfo` проверяется на равенство `pubspec.yaml` тестом `test/core/config/app_info_test.dart`.
* **`AppLogger` (`lib/core/logging/app_logger.dart`):** пишет в `$XDG_STATE_HOME/<appId>/desks.log` (по умолчанию `~/.local/state/...`), ротирует при достижении `512 КБ` (до 3 архивных файлов `.1`–`.3`), никогда не выбрасывает исключения ввода-вывода и подключается к `FlutterError.onError` и `PlatformDispatcher.instance.onError`.

---

## 6. Стандарты кодирования, тестирование и CI

### Кодогенерация и линтинг

После любых изменений в `@freezed`-классах или Drift-таблицах/DAO выполните:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Стандарты кодирования (`analysis_options.yaml`):

* `very_good_analysis` + `strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`;
* `always_use_package_imports: true`, `prefer_const_constructors: true`, `prefer_final_locals: true`, `avoid_print: true`;
* Форматирование строго на ширину 80 символов: `dart format --line-length 80`;
* На Flutter `>=3.50` виджеты сохраняют `package:flutter/material.dart` (0 ошибок и 0 предупреждений в `dart analyze`).

### Уровни тестирования

| Уровень | Расположение | Что проверяется |
| --- | --- | --- |
| Domain & Fixtures | `test/core/`, `test/features/*/domain/` | Value Objects, `PositionCalculator`, кросс-стековые JSON-векторы (`openspec_fixtures_test.dart`) |
| Application | `test/features/*/application/` | Сервисы (`mocktail`), порядок валидации, сериализация сессии, матрица владения |
| Infrastructure & DB | `test/core/database/`, `test/features/*/infrastructure/` | Drift DAO (`NativeDatabase.memory()`), `DatabaseBootstrap` на реальных файлах, `SchemaVerifier`, `PasswordHasher`, фейк `ISessionStorage` |
| Presentation | `test/features/*/presentation/`, `test/app_test.dart` | `bloc_test` для всех BLoC/Cubit (в т.ч. `CardChecklistCubit`, `TodayBoardBloc`, `UserPreferencesCubit`), widget-тесты страниц и диалогов (`EditCardDialog` + чек-листы, `CardChecklistBadge`, `CardPreviewDialog`), DnD досок/колонок/карточек, редиректы `GoRouter` (`/boards/today`) |
| Integration (E2E) | `integration_test/app_test.dart` | Сквозные сценарии на Linux с реальным `dbus-run-session` |

### Полный чеклист проверок перед слиянием в `main`

Все перечисленные команды выполняются локально и автоматически дублируются в `.github/workflows/ci.yml` (Ubuntu 24.04):

```bash
dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool
dart run build_runner build && git diff --exit-code lib/ test/
dart analyze
flutter test --coverage
dbus-run-session -- flutter test -d linux integration_test/
./tool/build_deb.sh
./tool/build_docs.sh
```

*(В headless-среде и CI для интеграционных тестов добавляйте `xvfb-run -a` перед `dbus-run-session`.)*

---

## 7. Сборка `.deb`-пакета и процесс релиза (Linux — `.deb`)

### Воспроизводимая сборка `.deb`

Рекомендуемый способ сборки — скрипт `./tool/build_deb.sh`:

```bash
./tool/build_deb.sh
```

Если релизный бандл Flutter (`build/linux/x64/release/bundle`) уже собран, можно переупаковать пакет без перекомпиляции:

```bash
./tool/build_deb.sh --skip-build
```

Что делает `tool/build_deb.sh`:

1. Извлекает семантическую версию из `pubspec.yaml` (например, `1.7.0`).
2. Запускает `flutter build linux --release --dart-define="DESKS_APP_VERSION=${VERSION}"` (если не передан `--skip-build`) и проверяет наличие `desks` и `lib/libsqlite3.so`.
3. Автоматически вычисляет минимально требуемую версию `libc6 (>= ...)` через `readelf -V` по ELF-бинарникам.
4. Генерирует `DEBIAN/control`, `DEBIAN/postinst`, `DEBIAN/postrm`, ярлык `/usr/share/applications/ru.itwk.desks.desktop` и включает иконки `ru.itwk.desks.svg` и `ru.itwk.desks.png`.
5. Упаковывает `build/deb/desks_<VERSION>_amd64.deb`, вычисляет `desks_<VERSION>_amd64.deb.sha256` и при наличии `lintian` запускает его проверку.

Переменная окружения `DEB_MAINTAINER` позволяет переопределить поле `Maintainer` в `DEBIAN/control`. Подробная ручная процедура сборки и перегенерации PNG-иконки из SVG также документирована в `linux/packaging/deb.md`.

### Git-workflow и публикация релизов

1. Каждая новая версия разрабатывается в отдельной ветке от `main` (`feat/<name>`, `fix/<name>`, `release/<version>`).
2. Перед релизом обновите версию в `pubspec.yaml` (например, `1.7.0+11`), заполните секцию в `CHANGELOG.md` (дата, изменения, заметки о `schemaVersion`), обновите всю документацию (`.md`, скриншоты при изменении UI и `.pdf`) и пройдите полный прогон проверок.
3. После слияния в `main` создайте аннотированный git-тег и опубликуйте релиз (готовые `.deb` **никогда не коммитятся в git**):

```bash
git checkout main
git tag -a "v1.7.0" -m "Release 1.7.0"
git push origin "v1.7.0"

./tool/build_deb.sh
gh release create "v1.7.0" \
  build/deb/desks_1.7.0_amd64.deb \
  build/deb/desks_1.7.0_amd64.deb.sha256 \
  --title "Desks v1.7.0" \
  --notes-file RELEASE_NOTES.md
```

---

## 8. Документация, сборка PDF и правила синхронизации

### Многоплатформенная структура `docs/`

```text
docs/
├── README.md                          # Общий индекс и матрица платформ
├── assets/diagrams/                   # Архитектурная и ER-диаграммы (.png)
├── screenshots/
│   └── linux-deb/                     # Скриншоты интерфейса для платформы Linux (.deb)
├── user/
│   └── linux-deb/
│       ├── user-guide.md              # Руководство пользователя (Markdown)
│       └── user-guide.pdf             # Руководство пользователя (PDF)
└── developer/
    └── linux-deb/
        ├── developer-guide.md         # Руководство разработчика (Markdown)
        └── developer-guide.pdf        # Руководство разработчика (PDF)
```

#### Как добавить новую платформу (например, `web-symfony`, `windows-exe`, `macos-dmg`)

1. Создайте профиль платформы в `openspec/platforms/<platform>.md`.
2. Создайте каталоги `docs/user/<platform>/`, `docs/developer/<platform>/` и `docs/screenshots/<platform>/`.
3. Добавьте `user-guide.md` и `developer-guide.md` для новой платформы, при необходимости добавьте отображаемое имя платформы в `PLATFORM_LABELS` в `tool/build_docs_pdf.py` (сами файлы `.md` скрипт обнаруживает автоматически) и обновите таблицу платформ в `docs/README.md` и корневом `README.md`.
4. Пересоберите PDF-файлы через `./tool/build_docs.sh`.

### Инструменты автоматической генерации документации

| Задача | Команда | Результат |
| --- | --- | --- |
| Перегенерировать все 26 реальных скриншотов UI (Linux `.deb`, со встроенным шрифтом `GolosText` через `FontLoader`) | `flutter test tool/capture_screenshots_test.dart` | `docs/screenshots/linux-deb/*.png` |
| Перегенерировать диаграммы архитектуры и БД | `python3 tool/generate_diagrams.py` | `docs/assets/diagrams/*.png` |
| Пересобрать все `.pdf` из `.md` | `python3 tool/build_docs_pdf.py` | `docs/{user,developer}/<platform>/*.pdf` |
| Пересобрать диаграммы и все `.pdf` одной командой | `./tool/build_docs.sh` | Диаграммы + все `.pdf` |
| Полная пересборка (скриншоты + диаграммы + `.pdf`) | `./tool/build_docs.sh --with-screenshots` | Скриншоты + диаграммы + все `.pdf` |

Скрипт `tool/build_docs_pdf.py` использует стандартные библиотеки Ubuntu (`libcairo2` + `libpangocairo-1.0-0` через `tool/cairo_pango.py`), не требует браузера или подключения к интернету и автоматически формирует титульный блок, оглавление с номерами страниц, закладки PDF (outline), таблицы, блоки кода, выноски и встроенные скриншоты.

### Обязательное правило синхронизации документации (для разработчиков и ИИ-агентов)

> **Важно:** данное правило обязательно для всех участников разработки и зафиксировано для ИИ-агентов в `AGENTS.md`, `CLAUDE.md` и `.cursor/rules/project.mdc`. **Любое изменение кода, UI, БД, сборки или поведения обязано сопровождаться синхронным обновлением всех затронутых типов документации — включая как `.md`, так и пересобранные `.pdf` (и скриншоты при правках интерфейса).**

| Что изменилось в проекте | Какие виды документации нужно обновить |
| --- | --- |
| Продуктовые правила, валидация, тексты UI, контракты | `openspec/changes/`, `openspec/specs/`, `openspec/fixtures/`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`, `CHANGELOG.md` |
| Внешний вид экранов, диалоги, цвета, навигация | Перегенерировать скриншоты (`flutter test tool/capture_screenshots_test.dart`), обновить `docs/user/<platform>/user-guide.{md,pdf}`, при необходимости `CHANGELOG.md` |
| Архитектура, слои DDD, зависимости, DI, тесты, CI | `desks_flutter.md`, `docs/assets/diagrams/` (`python3 tool/generate_diagrams.py`), `docs/developer/<platform>/developer-guide.{md,pdf}`, `README.md` |
| Схема БД (`schemaVersion`), `DatabaseBootstrap`, пути хранения | `openspec/specs/data_model.md`, `openspec/platforms/`, `drift_schemas/`, `CHANGELOG.md`, `docs/assets/diagrams/`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}` |
| Упаковка, установка, обновление, откат, удаление (`.deb` и др.) | `linux/packaging/deb.md`, `README.md`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`, `CHANGELOG.md` |
| Добавление новой целевой платформы | `openspec/platforms/<platform>.md`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`, `docs/screenshots/<platform>/`, `docs/README.md`, `README.md` |

Перед завершением любой задачи обязательно выполните `./tool/build_docs.sh` (или `./tool/build_docs.sh --with-screenshots`, если менялся UI), чтобы файлы `.pdf` всегда оставались полностью синхронными с `.md` и скриншотами.
