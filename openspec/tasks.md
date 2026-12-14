# План атомарных задач (Этапы 0–4)

Этот файл разбивает реализацию из `desks_flutter.md` на **18 атомарных шагов MVP** (`T-01…T-18`) и последующие задачи патч-релизов (`T-19…T-21`), рассчитанные на выполнение агентскими сессиями (в том числе быстрыми и бюджетными моделями).

## Правила работы по шагам

1. **Один шаг — один чистый чат.** Не копите контекст между шагами.
2. **Читайте только нужные спеки**, указанные в карточке шага, и `openspec/project.md`.
3. **Цикл TDD и трассировка OpenSpec:** сначала падающий тест по `Scenario:` из `openspec/specs/` → затем минимальная реализация → рефакторинг. Названия `group`/`test` должны явно ссылаться на соответствующие `Requirement` и `Scenario` из спецификации.
4. **Не переходите к следующему шагу**, пока не пройдёт команда проверки текущего шага без ошибок и предупреждений `dart analyze`. После успешной проверки отметьте шаг `[x]` в трекере ниже.
5. **Не редактируйте `*.g.dart` и `*.freezed.dart` вручную.** После изменений в `freezed`/`drift`-классах запускайте:
   `dart run build_runner build --delete-conflicting-outputs`
6. **Сверяйте установленные версии пакетов** (`freezed`, `drift`, `fpdart`, `go_router`) по `pubspec.lock`, а не по памяти.
7. **Изменение контракта:** если по ходу реализации нужно отклониться от `openspec/specs/` или `openspec/project.md`, не меняйте контракт молча — сначала зафиксируйте предложение в `openspec/changes/`.

## Прогресс (58 / 59)

- [x] `T-01` — Инициализация Flutter Linux-проекта и зависимостей
- [x] `T-02` — Базовая структура папок, DI, тема и локализация
- [x] `T-03` — Core Domain (`UniqueId`, `ValueObject`, базовые ошибки)
- [x] `T-04` — `DatabaseBootstrap` (integrity check + атомарный SQLite backup)
- [x] `T-05` — `AppDatabase` (Drift), фатальный экран и каркас `GoRouter`
- [x] `T-06` — Auth Domain
- [x] `T-07` — Auth Infrastructure (`PasswordHasher`, `UsersDao`, `SqliteAuthRepository`)
- [x] `T-08` — Auth Application (`AuthService`)
- [x] `T-09` — Auth Presentation (`AuthBloc`, формы, `/splash`, `/login`, `/register`)
- [x] `T-10` — Kanban Domain и алгоритм позиций
- [x] `T-11` — Вертикальный срез: Kanban Infrastructure (чтение и создание)
- [x] `T-12` — Вертикальный срез: Kanban Application + базовый UI (`/boards`, `/boards/:boardId`)
- [x] `T-13` — Kanban CRUD (rename / update / delete) в Infrastructure и Application
- [x] `T-14` — Kanban UI для CRUD, диалогов и превью описаний
- [x] `T-15` — Транзакции `reorderLists` и `moveCard` по `targetIndex`
- [x] `T-16` — Техпрототип и интеграция DnD на `/boards/:boardId`
- [x] `T-17` — Сквозные `integration_test` на Linux
- [x] `T-18` — Финальный аудит качества и ручная проверка на Ubuntu
- [x] `T-19` — (`P0-1`) Crash-recovery SQLite в `DatabaseBootstrap` и покрытие веток отказов
- [x] `T-20` — (`P0-2`) Изоляция секретов, обработка ошибок запуска/`Isolate` и владение сессией в `AuthService`
- [x] `T-21` — (`P0-3`) Single-instance на Linux, разделение dev/release `APPLICATION_ID` и ключа Keyring
- [x] `T-22` — Схема БД `v2` (`backup_settings`), миграция `v1 → v2`, `drift_schema_v2.json` и `SchemaVerifier`
- [x] `T-23` — `AppInfo` (версия + GitHub URL) и Linux GTK3-канал (`openUrl`, `pickDirectory`)
- [x] `T-24` — Settings & Backup Domain, Infrastructure (`SettingsDao`, `SqliteBackupExecutor`) и Application (`BackupService`)
- [x] `T-25` — Главное меню, диалог «О программе», экран `/settings`, роутер и стартовый бэкап
- [x] `T-26` — Сквозной `integration_test`, синхронизация документации, скриншотов, диаграмм и `.pdf`
- [x] `T-27` — GTK3-канал `pickBackupFile` и порт `IBackupFilePicker`
- [x] `T-28` — Domain восстановления (`BackupFilePath`, `RestoreResult`, `BackupFailure`, `IBackupRestorer`)
- [x] `T-29` — `AppReloadController`, `SqliteBackupRestorer` и расширение `BackupService`
- [x] `T-30` — UI восстановления в `/settings`, `RestoreConfirmDialog`, `DesksApp` и `DatabaseFatalErrorApp`
- [x] `T-31` — E2E `integration_test`, синхронизация документации, скриншотов, диаграмм и `.pdf` для `v1.2.0`
- [x] `T-32` — Схема БД `v3` (`board_lists.color_hex`, `cards.color_hex`), миграция `v2 → v3`, `drift_schema_v3.json` и обновление `SqliteBackupRestorer`
- [x] `T-33` — Kanban Domain, Application и Infrastructure для смены цвета досок, колонок и карточек
- [x] `T-34` — Компоновка карточек (полная ширина, минимальный отступ, прижатие к верху), меню доски/колонки/карточки и `ColorPickerDialog`
- [x] `T-35` — E2E `integration_test` для компоновки карточек, меню и цветов (`v1.3.0`)
- [x] `T-36` — Синхронизация руководств, скриншотов, диаграмм, `CHANGELOG.md` и `.pdf` для `v1.3.0`
- [x] `T-37` — Спецификация OpenSpec для DnD досок, переноса карточек между досками и копирования карточек (`v1.4.0`)
- [x] `T-38` — Схема БД `v4` (`boards.position`, `idx_boards_owner_pos`), миграции `v1/v2/v3 → v4`, `drift_schema_v4.json`, `SchemaVerifier` и `SqliteBackupRestorer`
- [x] `T-39` — Kanban Domain, Infrastructure и Application (`Board.position`, `BoardWithLists`, `reorderBoards`, `listBoardsWithLists`, `moveCardToBoard`, `copyCard`)
- [x] `T-40` — Presentation (`BoardsBloc` `sequential()`, DnD сетки досок на `/boards`, меню карточки из 5 пунктов, `CardTransferDialog`)
- [x] `T-41` — Сквозной `integration_test` для DnD досок и переноса/копирования карточек (`v1.4.0`)
- [x] `T-42` — Синхронизация руководств, скриншотов, диаграмм, `CHANGELOG.md` и `.pdf` для `v1.4.0`
- [x] `T-43` — Change proposal и синхронизация OpenSpec для виртуальной доски «Сегодня» (`v1.5.0`)
- [x] `T-44` — Схема БД `v5` (`user_settings`), миграции `v1..v4 → v5`, `drift_schema_v5.json`, `SchemaVerifier` и `SqliteBackupRestorer`
- [x] `T-45` — Domain, Infrastructure и Application для `UserPreferences` и реактивной проекции `TodayBoard`
- [x] `T-46` — Presentation (`/settings` переключатель «Сегодня», красная плитка на `/boards`, `/boards/today`, `GoRouter`)
- [x] `T-47` — Сквозной E2E `integration_test` для виртуальной доски «Сегодня» (`v1.5.0`)
- [x] `T-48` — Синхронизация руководств, диаграмм, скриншотов, `CHANGELOG.md` и `.pdf` для `v1.5.0`
- [x] `T-49` — Change proposal и синхронизация OpenSpec для вложенных чек-листов карточек (`v1.6.0`)
- [x] `T-50` — Схема БД `v6` (`card_checklist_items`), миграции `v1..v5 → v6`, `drift_schema_v6.json`, `SchemaVerifier` и `SqliteBackupRestorer`
- [x] `T-51` — Domain, Infrastructure и Application для чек-листов карточек (`ChecklistItemTitle`, `ChecklistItem`, `ChecklistProgress`, `KanbanDao`, `SqliteKanbanRepository`, `BoardDetailService`)
- [x] `T-52` — Presentation (`CardChecklistBadge`, `CardChecklistCubit`, `EditCardDialog`, `CardPreviewDialog`, `BoardDetailPage`) и widget-тесты
- [x] `T-53` — Сквозной E2E `integration_test` для вложенных чек-листов (`v1.6.0`)
- [x] `T-54` — Синхронизация руководств, диаграмм, скриншотов, `CHANGELOG.md` и `.pdf` для `v1.6.0`
- [x] `T-55` — Change proposal и синхронизация OpenSpec для чек-листов при создании карточки, DnD пунктов, компактного шага и макета диалогов (`v1.7.0`)
- [x] `T-56` — Версия `1.7.0+11`, Domain, Infrastructure и Application (`ChecklistItemDraft`, атомарный `createCard` с чек-листом, `reorderChecklistItems`)
- [x] `T-57` — Presentation (`CardChecklistSection`, `CardChecklistCubit.draft()` / `reorderItem`, `CreateCardDialog`, `EditCardDialog`, `CardPreviewDialog`, `cardDialogMaxWidth` ≤ 50%, автоперенос слов) и widget-тесты
- [x] `T-58` — Сквозной E2E `integration_test` для создания с чек-листом, DnD пунктов и ширины диалога (`v1.7.0`)
- [ ] `T-59` — Синхронизация руководств, диаграмм, скриншотов, `CHANGELOG.md` и `.pdf` для `v1.7.0`

---

## Шпаргалка по 3 критичным техническим узлам

### 1. `DatabaseBootstrap` (до монтирования `GoRouter`)

Нельзя делать резервную копию внутри Drift `onUpgrade` (там уже открыта транзакция) и нельзя копировать `app.db` через `File.copy` (риск несогласованного снапшота в WAL). Порядок в `DatabaseBootstrap`:

1. Если `app.db` уже существует — проверить `lengthSync() > 0` и открыть сырой хендл через `package:sqlite3` в режиме `OpenMode.readWrite`, чтобы SQLite мог выполнить штатный crash-recovery (горячий `-journal` или WAL/`-wal`/`-shm`).
2. Выполнить `PRAGMA quick_check;` — при ошибке или результате, отличном от `ok`, классифицировать `SqliteException` по первичному `resultCode` (`SQLITE_CORRUPT`/`SQLITE_NOTADB` → `corruptedDatabase`, операционные ошибки вроде `SQLITE_BUSY`/`SQLITE_LOCKED`/`SQLITE_READONLY*`/`SQLITE_PERM`/`SQLITE_IOERR`/`SQLITE_CANTOPEN` → `openFailed`), закрыть хендл и вернуть фатальную ошибку (не перезаписывая `app.db`).
3. Сразу перевести соединение в `PRAGMA query_only = ON;` и прочитать `PRAGMA user_version;`.
4. Если `0 < userVersion < targetSchemaVersion`:
   * Проверить `app.db.pre-migration-v$userVersion`: если файл существует и его размер `> 0`, **не перезаписывать** его.
   * Иначе открыть целевую БД `sqlite3.open(tmpPath)` (`app.db.pre-migration-v$userVersion.tmp`), прогнать `sourceDb.backup(destDb)` до конца, вызвать `destDb.close()`, затем атомарно `File(tmpPath).renameSync(backupPath)`.
   * При любой ошибке удалить `.tmp` (и sidecar-файлы), закрыть хендлы и вернуть фатальную ошибку.
5. Закрыть сырой `sourceDb.close()` **до** открытия Drift `NativeDatabase(File(dbPath))` (ошибка закрытия после успешной проверки → `openFailed`).
6. Открыть Drift `AppDatabase` с `PRAGMA foreign_keys = ON` и выполнить `onUpgrade`.

### 2. Индекс `targetIndex` при DnD (`reorderLists` и `moveCard`)

`targetIndex` — это индекс вставки в списке **без перетаскиваемого элемента** (`0..remaining.length`):

* Пример для `[A, B, C]` (исходный индекс `A` = `0`):
  * Перенос `A` после `B` (между `B` и `C`): список без `A` = `[B, C]`, `targetIndex = 1`. Новая позиция = `(pos(B) + pos(C)) / 2.0`.
  * Возврат `A` на прежнее место: список без `A` = `[B, C]`, `targetIndex = 0 == sourceIndexInFullList (0)` → **no-op**, сервис не вызывается.
* `IKanbanRepository` читает актуальных соседей и при зазоре `< 0.001` перенумеровывает **только элементы контейнера без переносимого** (`1024.0, 2048.0, ...`), после чего пересчитывает позицию переносимого — всё в одной SQLite-транзакции.

### 3. `AuthBloc` и переход `/register` → `/login`

* `authenticated(User user, {bool isLoggingOut = false, AuthFailure? failure})` — при нажатии «Выйти» сначала эмитит `isLoggingOut: true, failure: null`, при ошибке Keyring — `isLoggingOut: false, failure: AuthFailure.storageFailure`.
* При `AuthFailure.registrationSessionFailure` блок остаётся в `unauthenticated(failure: AuthFailure.registrationSessionFailure)`, а `BlocListener` на `/register` явно вызывает `context.go('/login')`.

---

## Этап 0. Каркас

### `T-01` — Инициализация Flutter Linux-проекта и зависимостей
* **Читать:** `openspec/project.md`, `desks_flutter.md` (§2, §6, §8).
* **Сделать:**
  * Выполнить в корне репозитория `flutter create --org ru.itwk --platforms=linux --project-name desks .`.
  * Прописать зависимости в `pubspec.yaml` (`flutter_localizations`, `drift`, `sqlite3_flutter_libs`, `sqlite3`, `path_provider`, `path`, `flutter_bloc`, `bloc_concurrency`, `fpdart`, `freezed_annotation`, `get_it`, `flutter_secure_storage`, `cryptography`, `go_router`, `uuid`) и dev-зависимости (`build_runner`, `drift_dev`, `freezed`, `very_good_analysis`, `mocktail`, `bloc_test`, `integration_test`).
  * Создать `analysis_options.yaml` из `desks_flutter.md` §6.
  * Проверить `linux/CMakeLists.txt`: `APPLICATION_ID` = `ru.itwk.desks`, `BINARY_NAME` = `desks`.
* **Проверка:**
  `flutter pub get && dart analyze && flutter build linux --debug`

### `T-02` — Базовая структура папок, DI, тема и локализация
* **Читать:** `openspec/project.md`, `desks_flutter.md` (§3, §8).
* **Сделать:**
  * Создать каркас каталогов `lib/core/{di,database,domain,router,theme}` и `lib/features/{auth,kanban}/{domain,application,infrastructure,presentation}`.
  * Настроить `lib/core/di/injection.dart` (ручной `get_it`), базовую светлую тему с русским заголовком окна «Доски» и `MaterialApp.router` с `Locale('ru')` и `GlobalMaterialLocalizations`/`GlobalWidgetsLocalizations`/`GlobalCupertinoLocalizations`.
  * Добавить smoke-тест проверки `Locale('ru')` и задокументировать/проверить фактический путь `getApplicationSupportDirectory()` на Ubuntu (`~/.local/share/ru.itwk.desks`).
* **Проверка:**
  `dart format --set-exit-if-changed --line-length 80 lib test && dart analyze && flutter test`

---

## Этап 1. Core

### `T-03` — Core Domain (`UniqueId`, `ValueObject`, базовые ошибки)
* **Читать:** `openspec/project.md`, `desks_flutter.md` (§3).
* **Сделать:**
  * Реализовать `UniqueId` (генерация UUID v4, `fromUniqueString`), базовый `ValueObject` и общие типы ошибок.
  * Написать unit-тесты в `test/core/domain/`.
* **Проверка:**
  `dart analyze && flutter test test/core/domain/`

### `T-04` — `DatabaseBootstrap` (integrity check + атомарный SQLite backup)
* **Читать:** `openspec/project.md` (Надёжность данных), `desks_flutter.md` (§4), шпаргалку №1 выше.
* **Сделать:**
  * Реализовать `DatabaseBootstrap` с инъекцией пути файла, `targetSchemaVersion` и хука миграции/ошибки backup для тестов.
  * Покрыть файловыми тестами в `test/core/database/database_bootstrap_test.dart`: чистая БД, повреждённый файл (`PRAGMA quick_check` fail, файл не изменён), создание `app.db.pre-migration-v1` при апгрейде, сохранение существующего валидного `pre-migration-v1` без перезаписи, отмена миграции и удаление `.tmp` при сбое backup.
* **Проверка:**
  `dart analyze && flutter test test/core/database/database_bootstrap_test.dart`

### `T-05` — `AppDatabase` (Drift), фатальный экран и каркас `GoRouter`
* **Читать:** `openspec/project.md`, `openspec/specs/auth/spec.md` (Редиректы), `desks_flutter.md` (§3, §4).
* **Сделать:**
  * Описать 4 таблицы Drift (`users`, `boards`, `board_lists`, `cards`), индексы, `PRAGMA foreign_keys = ON`, `schemaVersion = 1` и прогнать `build_runner`.
  * Создать экран фатальной ошибки БД («Не удалось открыть данные. Файл базы не изменён.») и связать запуск в `main.dart` с `DatabaseBootstrap` до монтирования `GoRouter`.
  * Создать каркас `AuthBloc` (`unknown`, `authenticated`, `unauthenticated`) и `GoRouter` со всеми редиректами (включая неизвестный маршрут).
  * Написать тесты в `test/core/database/` (схема, `UNIQUE COLLATE NOCASE`, `ON DELETE CASCADE`) и `test/core/router/`.
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/core/`

---

## Этап 2. Auth

### `T-06` — Auth Domain
* **Читать:** `openspec/specs/auth/spec.md` (email, пароль, ошибки).
* **Сделать:**
  * Реализовать `EmailAddress` (`trim().toLowerCase()`, regex, `String.length <= 254`), `Password` (без `trim`, `8 <= String.length <= 128`), `User`, `AuthFailure` (все 9 вариантов, включая `registrationSessionFailure`), `IAuthRepository`.
  * Написать unit-тесты на все граничные случаи в `test/features/auth/domain/`.
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/auth/domain/`

### `T-07` — Auth Infrastructure (`PasswordHasher`, `UsersDao`, `SqliteAuthRepository`)
* **Читать:** `openspec/specs/auth/spec.md` (Хеш пароля, Регистрация, Вход, Старт, Выход).
* **Сделать:**
  * Реализовать `PasswordHasher`: PBKDF2-HMAC-SHA256, 100 000 итераций, соль 16 байт, хеш 32 байта, формат `pbkdf2_sha256$100000$<salt_b64>$<hash_b64>`, постоянное время сравнения, выполнение в `Isolate.run(...)`.
  * Реализовать `UsersDao`, обёртку `ISessionStorage` над `FlutterSecureStorage` (ключ `current_user_id`), `SqliteAuthRepository`.
  * Написать тесты в `test/features/auth/infrastructure/` (формат хеша, разные соли, `COLLATE NOCASE`, частичный успех регистрации → `registrationSessionFailure`, сбои чтения/записи/удаления Keyring, осиротевший ключ и сбой его удаления).
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/auth/infrastructure/`

### `T-08` — Auth Application (`AuthService`)
* **Читать:** `openspec/specs/auth/spec.md`, `desks_flutter.md` (§3).
* **Сделать:**
  * Реализовать `AuthService` (`register`, `login`, `getCurrentUser`, `logout`), включая проверку совпадения пароля до хеширования и все 6 сценариев `getCurrentUser`.
  * Написать тесты с `mocktail` в `test/features/auth/application/`.
* **Проверка:**
  `dart analyze && flutter test test/features/auth/application/`

### `T-09` — Auth Presentation (`AuthBloc`, формы, `/splash`, `/login`, `/register`)
* **Читать:** `openspec/specs/auth/spec.md` (все разделы, особенно Редиректы и Тексты форм), шпаргалку №3 выше.
* **Сделать:**
  * Доработать `AuthBloc` (`isLoggingOut`, `failure`, очистка transient-ошибок), реализовать `LoginFormCubit`, `RegisterFormCubit`, маппер `AuthFailure` → дословные русские строки.
  * Сверстать `/splash`, `/login`, `/register` (без `TextField.maxLength`, пустой пароль через `isEmpty`, блокировка кнопки submit во время async-запроса, явный `context.go('/login')` при `registrationSessionFailure`).
  * Написать `bloc_test` и widget-тесты в `test/features/auth/presentation/`.
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/auth/`

---

## Этап 3. Kanban

### `T-10` — Kanban Domain и алгоритм позиций
* **Читать:** `openspec/specs/kanban/ordering.md`, `boards.md`, `lists.md`, `cards.md`, `desks_flutter.md` (§3).
* **Сделать:**
  * Реализовать VO (`BoardTitle`, `ListTitle`, `CardTitle`, `CardDescription`, `BoardColor` с палитрой из 8 цветов, `Position` с инвариантом `isFinite && > 0`), сущности (`Board`, `BoardList`, `KanbanCard`), агрегаты (`BoardDetail`, `BoardListWithCards`), `KanbanFailure`, `IKanbanRepository`.
  * Реализовать чистый доменный калькулятор позиций и перенумерации (включая зазор `< 0.001` и вставку в начало при `first < 0.002`).
  * Покрыть unit-тестами в `test/features/kanban/domain/`.
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/kanban/domain/`

### `T-11` — Вертикальный срез: Kanban Infrastructure (чтение и создание)
* **Читать:** `openspec/specs/kanban/boards.md`, `lists.md`, `cards.md`, `desks_flutter.md` (§3, §4).
* **Сделать:**
  * Реализовать `KanbanDao`, мапперы и первую часть `SqliteKanbanRepository`: `watchBoards`, `createBoard`, `watchBoard` (`Stream<Either<KanbanFailure, BoardDetail>>`), `createList`, `createCard`.
  * Покрыть Drift in-memory тестами в `test/features/kanban/infrastructure/` (сортировки `created_at DESC, id ASC` и `position ASC, id ASC`, скрытие чужих досок, `boardNotFound` в `watchBoard`).
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/kanban/infrastructure/`

### `T-12` — Вертикальный срез: Kanban Application + базовый UI (`/boards`, `/boards/:boardId`)
* **Читать:** `openspec/specs/kanban/boards.md`, `lists.md`, `cards.md`.
* **Сделать:**
  * Реализовать `BoardsService`, `BoardDetailService`, `BoardsBloc`, `BoardDetailBloc` (пока для чтения и создания).
  * Сверстать `/boards` (сетка досок, пустое состояние, кнопка «Выйти» с `isLoggingOut` и показом `storageFailure`, диалог создания доски) и `/boards/:boardId` (пустая доска, отображение колонок и карточек, создание колонки и карточки, возврат на `/boards` при `boardNotFound`).
  * Написать базовые `bloc_test` и widget-тесты вертикального среза.
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/kanban/`

### `T-13` — Kanban CRUD (rename / update / delete) в Infrastructure и Application
* **Читать:** `openspec/specs/kanban/boards.md`, `lists.md`, `cards.md`.
* **Сделать:**
  * Добавить `renameBoard`, `deleteBoard`, `renameList`, `deleteList`, `updateCard`, `deleteCard` в `KanbanDao`, `SqliteKanbanRepository`, `BoardsService`, `BoardDetailService`.
  * Строго реализовать единую матрицу владения: чужая/отсутствующая доска → `boardNotFound`; отсутствующая/чужая/от другой доски колонка → `listNotFound`; отсутствующая/чужая карточка → `cardNotFound`.
  * Написать Drift in-memory и `mocktail`-тесты (включая каскадное удаление и отсутствие пересчёта соседних позиций).
* **Проверка:**
  `dart analyze && flutter test test/features/kanban/infrastructure/ test/features/kanban/application/`

### `T-14` — Kanban UI для CRUD, диалогов и превью описаний
* **Читать:** `openspec/specs/kanban/boards.md`, `lists.md`, `cards.md`, `openspec/project.md` (Десктопный UX).
* **Сделать:**
  * Добавить все диалоги (`AlertDialog` переименования/удаления доски и колонки, `AlertDialog` создания карточки с описанием, `Dialog` редактирования карточки + вложенный `AlertDialog` подтверждения удаления), действия переименования и удаления открытой доски в `AppBar` `/boards/:boardId`.
  * Реализовать превью непустого описания на плитке карточки (`maxLines: 2, overflow: TextOverflow.ellipsis`), `Escape`/`Enter`, блокировку кнопок во время async-операций, без `TextField.maxLength`.
  * Написать widget-тесты на все диалоги, отмену удаления, тексты ошибок и возврат на `/boards` после удаления открытой доски.
* **Проверка:**
  `dart analyze && flutter test test/features/kanban/presentation/`

### `T-15` — Транзакции `reorderLists` и `moveCard` по `targetIndex`
* **Читать:** `openspec/specs/kanban/ordering.md`, `lists.md`, `cards.md`, шпаргалку №2 выше.
* **Сделать:**
  * Реализовать `reorderLists` и `moveCard` в `SqliteKanbanRepository` и `BoardDetailService`: чтение соседей без переносимого, проверка принадлежности исходной и целевой колонок открытой доске, проверка зазора `< 0.001`, перенумерация (кроме переносимого) и пересчёт позиции в одной SQLite-транзакции.
  * Покрыть Drift in-memory и `mocktail`-тестами все сценарии `ordering.md`, `lists.md` (Перестановка) и `cards.md` (Перетаскивание), включая откат при сбое транзакции и колонка другой доски → `listNotFound`.
* **Проверка:**
  `dart analyze && flutter test test/features/kanban/infrastructure/ test/features/kanban/application/`

### `T-16` — Техпрототип и интеграция DnD на `/boards/:boardId`
* **Читать:** `openspec/specs/kanban/lists.md`, `cards.md`, `desks_flutter.md` (§5), шпаргалку №2 выше.
* **Сделать:**
  * Подключить трансформер `sequential()` из `bloc_concurrency` для событий перестановки/переноса в `BoardDetailBloc`.
  * Собрать и интегрировать `Draggable` / `DragTarget` (левая кнопка мыши без long-press): индикатор места вставки, пустая колонка как цель, автопрокрутка у краёв, явный горизонтальный `Scrollbar` для ряда колонок и вертикальные `Scrollbar` внутри колонок без конфликта с `Draggable`, отмена и no-op без вызова сервиса.
  * Написать `bloc_test` (последовательная очередь, откат UI при `databaseFailure`) и widget-тесты DnD.
* **Проверка:**
  `dart analyze && flutter test test/features/kanban/`

---

## Этап 4. Проверка

### `T-17` — Сквозные `integration_test` на Linux
* **Читать:** `openspec/specs/auth/spec.md`, `desks_flutter.md` (§7, §8).
* **Сделать:**
  * Написать 3 сквозных теста в `integration_test/`:
    1. Регистрация → доска → колонка → карточка → перезапуск с сохранённым `current_user_id` → данные на месте.
    2. Выход → повторный вход тем же паролем.
    3. Частичный успех регистрации (SQLite ok, fake Keyring fail) → переход на `/login` с пояснением → успешный вход теми же данными.
* **Проверка:**
  `dbus-run-session -- flutter test -d linux integration_test/`

### `T-18` — Финальный аудит качества и ручная проверка на Ubuntu
* **Читать:** `openspec/project.md`, `desks_flutter.md` (§8).
* **Сделать:**
  * Проверить отсутствие замечаний `dart format` и `dart analyze`.
  * Прогнать `flutter test --coverage`, проверить, что каждый сценарий из `openspec/specs/` покрыт минимум одним тестом.
  * Выполнить ручную проверку на Ubuntu Desktop: GNOME Keyring, путь `~/.local/share/ru.itwk.desks/app.db`, русские контекстные меню, перетаскивание мышью с автопрокруткой, неизменность `app.db` при сбое backup.
* **Проверка:**
  `dart format --set-exit-if-changed --line-length 80 lib test integration_test && dart analyze && flutter test --coverage`

---

### `T-19` — (`P0-1`) Crash-recovery SQLite в `DatabaseBootstrap` и покрытие веток отказов
* **Читать:** `openspec/project.md`, `openspec/changes/fix-sqlite-crash-recovery.md`.
* **Сделать:**
  * Разрешить SQLite crash-recovery (hot `-journal` / WAL `-shm`) при старте в `DatabaseBootstrap` (`OpenMode.readWrite`, затем `PRAGMA quick_check` и `PRAGMA query_only = ON`).
  * Классифицировать ошибки открытия/блокировки (`SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_CANTOPEN`, `SQLITE_READONLY*`, `SQLITE_PERM`, `SQLITE_IOERR`) как `openFailed`, а `SQLITE_CORRUPT`/`SQLITE_NOTADB` как `corruptedDatabase`.
  * Добавить тесты hot-journal recovery, файловых прав (`chmod 444`/`555`) и всех веток отказов `DatabaseBootstrap`.
* **Проверка:**
  `flutter test test/core/database/database_bootstrap_test.dart`

### `T-20` — (`P0-2`) Изоляция секретов, обработка ошибок запуска/`Isolate` и владение сессией в `AuthService`
* **Читать:** `openspec/specs/auth/spec.md`, `openspec/changes/fix-auth-session-and-secrets.md`.
* **Сделать:**
  * Замаскировать пароль в `Password` (`failedValue: '***'`) и в `toString()` у `LoginFormState`/`RegisterFormState`.
  * Защитить весь `buildRootApp()` в `lib/main.dart` блоком `try / on Object` с показом `DatabaseFatalErrorApp`, а также обернуть `PasswordHasher` calls в `SqliteAuthRepository` (`try / on Object`).
  * Перенести сериализованное владение записью/удалением сессии и broadcast-поток `sessionChanges` в `AuthService`, подписать `AuthBloc`, заблокировать кнопки перехода во время отправки форм.
* **Проверка:**
  `flutter test test/features/auth/ test/core/`

### `T-21` — (`P0-3`) Single-instance на Linux, разделение dev/release `APPLICATION_ID` и ключа Keyring
* **Читать:** `openspec/project.md`, `openspec/changes/fix-linux-single-instance.md`.
* **Сделать:**
  * Убрать `G_APPLICATION_NON_UNIQUE` в `linux/runner/my_application.cc`, защитить `gtk_window_present` с учётом версии GLib (`my_application_activate` / `my_application_local_command_line`).
  * Разделить `APPLICATION_ID` в `linux/CMakeLists.txt` (`ru.itwk.desks` в `Release`, `ru.itwk.desks.dev` в `Debug`/`Profile`) и ключ `SecureSessionStorage.currentUserIdKey` (`kReleaseMode ? 'current_user_id' : 'current_user_id.dev'`).
  * Обновить `openspec/project.md`, `.cursor/rules/project.mdc`, `desks_flutter.md`.
* **Проверка:**
  `flutter test test/features/auth/infrastructure/session_storage_test.dart && flutter build linux --debug`

---

## Этап 5. Меню приложения, настройки и резервное копирование (`v1.1.0`)

### `T-22` — Схема БД `v2` (`backup_settings`), миграция `v1 → v2`, `drift_schema_v2.json` и `SchemaVerifier`
* **Читать:** `openspec/changes/app-menu-and-backup-settings.md`, `openspec/specs/data_model.md`, `openspec/specs/settings/spec.md`.
* **Сделать:**
  * Добавить таблицу `BackupSettingsTable` (`backup_settings`, `id = 1`) и `SettingsDao` в `AppDatabase`, поднять `AppDatabase.latestSchemaVersion = 2` и реализовать транзакционный `onUpgrade` (`1 → 2`).
  * Сгенерировать `drift_schemas/drift_schema_v2.json` и `test/core/database/generated_migrations/`.
  * Покрыть тестами миграцию `v1 → v2` (сохранение всех пользовательских данных и pre-migration backup в `DatabaseBootstrap`).
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/core/database/`

### `T-23` — `AppInfo` (версия + GitHub URL) и Linux GTK3-канал (`openUrl`, `pickDirectory`)
* **Читать:** `openspec/specs/settings/spec.md`, `openspec/platforms/linux_flutter.md`.
* **Сделать:**
  * Добавить `AppInfo` (`lib/core/config/app_info.dart`) с unit-тестом синхронности с `pubspec.yaml`.
  * Добавить `IExternalUrlLauncher` / `IDirectoryPicker` (`lib/core/platform/desktop_platform_channel.dart`) и нативный GTK3 `FlMethodChannel` (`linux/runner/desktop_platform_channel.{h,cc}`) для `gtk_show_uri_on_window` и `GtkFileChooserNative`.
* **Проверка:**
  `dart analyze && flutter test test/core/config/ test/core/platform/ && flutter build linux --debug`

### `T-24` — Settings & Backup Domain, Infrastructure (`SettingsDao`, `SqliteBackupExecutor`) и Application (`BackupService`)
* **Читать:** `openspec/specs/settings/spec.md`, `openspec/specs/use_cases.md`.
* **Сделать:**
  * Реализовать pure Dart домен (`BackupDirectoryPath`, `RetentionDays`, `BackupSettings`, `BackupResult`, `BackupFailure`, `BackupFilenamePolicy`, интерфейсы портов).
  * Реализовать `SqliteBackupSettingsRepository` и `SqliteBackupExecutor` (SQLite Online Backup API в `Isolate.run`, `OpenMode.readOnly`, `PRAGMA quick_check`, атомарный `rename`, очистка копий старше `retentionDays` строго после успеха).
  * Реализовать `BackupService` (сериализация запусков, `statusStream`, запрет копирования при `isEnabled == false`, ручной и стартовый запуск).
* **Проверка:**
  `dart run build_runner build --delete-conflicting-outputs && dart analyze && flutter test test/features/settings/domain/ test/features/settings/infrastructure/ test/features/settings/application/`

### `T-25` — Главное меню, диалог «О программе», экран `/settings`, роутер и стартовый бэкап
* **Читать:** `openspec/specs/settings/spec.md`, `openspec/specs/auth/spec.md`.
* **Сделать:**
  * Добавить защищённый маршрут `/settings` в `GoRouter`, `AppMenuButton`, `AboutAppDialog`, `BackupSettingsCubit` и `SettingsPage`.
  * Встроить `AppMenuButton` на `/boards`, `/boards/:boardId`, `/settings`, `/login`, `/register` и подключить фоновый `runStartupBackupIfEnabled()` в `lib/main.dart`.
* **Проверка:**
  `dart analyze && flutter test test/core/router/ test/features/settings/presentation/ test/features/kanban/presentation/ test/features/auth/presentation/`

### `T-26` — Сквозной `integration_test`, синхронизация документации, скриншотов, диаграмм и `.pdf`
* **Читать:** `AGENTS.md`, `openspec/specs/settings/spec.md`.
* **Сделать:**
  * Добавить e2e-сценарий меню, настроек, ручного/стартового бэкапа, очистки устаревших копий и отключения бэкапа в `integration_test/app_test.dart`.
  * Обновить `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `linux/packaging/deb.md`, `docs/README.md`, `docs/user/linux-deb/user-guide.md`, `docs/developer/linux-deb/developer-guide.md`, `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart` и пересобрать артефакты через `./tool/build_docs.sh --with-screenshots`.
* **Проверка:**
  `dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool && dart analyze && flutter test --coverage && dbus-run-session -- flutter test -d linux integration_test/ && ./tool/build_docs.sh --with-screenshots && ./tool/build_deb.sh`

---

## Этап 6. Восстановление базы данных из резервной копии (`v1.2.0`)

### `T-27` — GTK3-канал `pickBackupFile` и порт `IBackupFilePicker`
* **Читать:** `openspec/changes/database-restore-from-backup.md`, `openspec/platforms/linux_flutter.md`.
* **Сделать:** добавить `handle_pick_backup_file` в `linux/runner/desktop_platform_channel.cc` и `IBackupFilePicker` / `FilePickerFailure` в `lib/core/platform/desktop_platform_channel.dart` с тестами.

### `T-28` — Domain восстановления (`BackupFilePath`, `RestoreResult`, `BackupFailure`, `IBackupRestorer`)
* **Читать:** `openspec/specs/settings/spec.md`, `openspec/specs/use_cases.md`.
* **Сделать:** реализовать `BackupFilePath`, `RestoreResult`, новые варианты `BackupFailure`, порт `IBackupRestorer` и unit-тесты.

### `T-29` — `AppReloadController`, `SqliteBackupRestorer` и расширение `BackupService`
* **Читать:** `openspec/specs/settings/spec.md`, `openspec/platforms/linux_flutter.md`.
* **Сделать:** реализовать `SqliteBackupRestorer` (проверка в `Isolate.run`, `PRAGMA quick_check`, структура таблиц/колонок, `foreign_key_check`, миграция `v1 → v2` на `.tmp`, защитная копия `pre-restore`, атомарный swap и откат), `AppReloadController` и взаимную блокировку в `BackupService`.

### `T-30` — UI восстановления в `/settings`, `RestoreConfirmDialog`, `DesksApp` и `DatabaseFatalErrorApp`
* **Читать:** `openspec/specs/settings/spec.md`.
* **Сделать:** добавить карточку восстановления в `SettingsPage`, `RestoreConfirmDialog`, живую перезагрузку в `DesksApp` (без запуска `runStartupBackupIfEnabled`), блок восстановления в `DatabaseFatalErrorApp`, DI в `injection.dart` и `main.dart`.

### `T-31` — E2E `integration_test`, синхронизация документации, скриншотов, диаграмм и `.pdf` для `v1.2.0`
* **Читать:** `AGENTS.md`, `openspec/specs/settings/spec.md`.
* **Сделать:** добавить сквозной e2e-сценарий восстановления в `integration_test/app_test.dart`, обновить `CHANGELOG.md`, `README.md`, `desks_flutter.md`, `linux/packaging/deb.md`, `docs/README.md`, руководства пользователя и разработчика (`.md` + `.pdf`), диаграммы и 17 скриншотов UI.
* **Проверка:**
  `dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool && dart analyze && flutter test --coverage && dbus-run-session -- flutter test -d linux integration_test/ && ./tool/build_docs.sh --with-screenshots && ./tool/build_deb.sh`

---

## Этап 7. Компоновка карточек, меню и цвета сущностей (`v1.3.0`)

### `T-32` — Схема БД `v3` (`board_lists.color_hex`, `cards.color_hex`), миграция `v2 → v3`, `drift_schema_v3.json` и обновление `SqliteBackupRestorer`
* **Читать:** `openspec/changes/kanban-menus-colors-and-card-layout.md`, `openspec/specs/data_model.md`.
* **Сделать:** поднять версию в `pubspec.yaml` (`1.3.0+6`) и `AppInfo` (`1.3.0`), добавить nullable-колонки `colorHex` в `BoardLists` и `Cards`, поднять `AppDatabase.latestSchemaVersion = 3`, реализовать миграцию `onUpgrade` (`v2 → v3` / `v1 → v3`), обновить `_validateDesksSchema` в `SqliteBackupRestorer`, снять `drift_schema_v3.json` и обновить тесты БД, миграций, `startup_test.dart`, `database_bootstrap_test.dart` и `sqlite_backup_restorer_test.dart`.

### `T-33` — Kanban Domain, Application и Infrastructure для смены цвета досок, колонок и карточек
* **Читать:** `openspec/specs/kanban/{boards,lists,cards}.md`, `openspec/specs/use_cases.md`.
* **Сделать:** добавить `BoardColor? color` в `BoardList` и `KanbanCard`, методы `updateBoardColor`, `updateListColor`, `updateCardColor` в `IKanbanRepository`, `BoardsService`, `BoardDetailService`, `KanbanDao`, `kanban_mappers.dart`, `SqliteKanbanRepository` и unit/infrastructure-тесты.

### `T-34` — Компоновка карточек (полная ширина, минимальный отступ, прижатие к верху), меню доски/колонки/карточки и `ColorPickerDialog`
* **Читать:** `openspec/specs/kanban/{boards,lists,cards}.md`, `openspec/platforms/linux_flutter.md`.
* **Сделать:** реализовать `ColorPickerDialog`, расширить меню доски на `/boards` и в шапке `/boards/:boardId` («Переименовать», «Изменить цвет», «Удалить»), добавить «Изменить цвет» в меню колонки, добавить меню карточки («Редактировать», «Изменить цвет», «Удалить»), растянуть карточки на всю внутреннюю ширину колонки с минимальным вертикальным отступом (`6 px`, сверху `4 px`), прижатием к верху и половинами `DragTarget` во время DnD, покрыть widget-тестами.

### `T-35` — E2E `integration_test` для компоновки карточек, меню и цветов (`v1.3.0`)
* **Читать:** `openspec/specs/kanban/{boards,lists,cards}.md`.
* **Сделать:** добавить сквозной e2e-сценарий в `integration_test/app_test.dart` (полная ширина карточек, минимальный отступ, изменение цвета доски/колонки/карточки, перезапуск, сброс цвета).

### `T-36` — Синхронизация руководств, скриншотов, диаграмм, `CHANGELOG.md` и `.pdf` для `v1.3.0`
* **Читать:** `AGENTS.md`, `openspec/changes/kanban-menus-colors-and-card-layout.md`.
* **Сделать:** обновить `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, руководства пользователя и разработчика (`.md` + `.pdf`), `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart` (19 скриншотов) и выполнить `./tool/build_docs.sh --with-screenshots`.
* **Проверка:**
  `dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool && dart analyze && flutter test --coverage && dbus-run-session -- flutter test -d linux integration_test/ && ./tool/build_docs.sh --with-screenshots`

---

## Этап 8. Перетаскивание досок, перенос карточек между досками и копирование карточек (`v1.4.0`)

### `T-37` — Change proposal и синхронизация OpenSpec (`v1.4.0`)
* **Читать:** `openspec/project.md`, `openspec/specs/data_model.md`, `openspec/specs/use_cases.md`, `openspec/specs/kanban/{boards,cards,ordering}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`.
* **Сделать:** оформить `openspec/changes/board-dnd-and-card-move-copy.md` и обновить канонические спецификации (схема БД `v4`, `boards.position`, `idx_boards_owner_pos(owner_id, position, id)`, `reorderBoards`, `listBoardsWithLists`, `moveCardToBoard`, `copyCard`, 5-пунктовое меню карточки, `CardTransferDialog`).

### `T-38` — Схема БД `v4` (`boards.position`, `idx_boards_owner_pos`), миграции `v1/v2/v3 → v4`, `drift_schema_v4.json`, `SchemaVerifier` и `SqliteBackupRestorer`
* **Читать:** `openspec/changes/board-dnd-and-card-move-copy.md`, `openspec/specs/data_model.md`, `openspec/platforms/linux_flutter.md`.
* **Сделать:** поднять версию в `pubspec.yaml` (`1.4.0+8`) и `AppInfo` (`1.4.0`), добавить `boards.position` (`REAL NOT NULL DEFAULT 1024.0`) и покрывающий индекс `idx_boards_owner_pos(owner_id, position, id)`, поднять `AppDatabase.latestSchemaVersion = 4`, реализовать транзакционную миграцию `onUpgrade` (`ROW_NUMBER()` backfill в порядке `created_at DESC, id ASC` + удаление `idx_boards_owner_created`), обновить `_validateDesksSchema` в `SqliteBackupRestorer`, снять `drift_schema_v4.json` и обновить тесты БД, миграций (`v1/v2/v3 → v4`), `startup_test.dart`, `database_bootstrap_test.dart` и `sqlite_backup_restorer_test.dart`.

### `T-39` — Kanban Domain, Application и Infrastructure для порядка досок, переноса между досками и копирования карточек
* **Читать:** `openspec/specs/kanban/{boards,cards,ordering}.md`, `openspec/specs/use_cases.md`.
* **Сделать:** добавить `Position position` в `Board`, сущность `BoardWithLists`, метод `PositionCalculator.prependPosition`, методы `reorderBoards`, `listBoardsWithLists`, `moveCardToBoard` и `copyCard` в `IKanbanRepository`, `BoardsService`, `BoardDetailService`, `KanbanDao`, `kanban_mappers.dart`, `SqliteKanbanRepository` (с общими хелперами `_resolveCardTransfer` и `_appendCardSlot`) и покрыть unit/infrastructure-тестами.

### `T-40` — DnD сетки досок (`/boards`), 5-пунктовое меню карточки `⋮` и `CardTransferDialog`
* **Читать:** `openspec/specs/kanban/{boards,cards,ordering}.md`, `openspec/platforms/linux_flutter.md`.
* **Сделать:** перевести `BoardsBloc` на `sequential()` для `BoardsReorderRequested` (с согласованием потока `watchBoards` и откатом при ошибке), добавить DnD плиток досок (`BoardDragData`, индикатор вставки, горизонтально-ограниченную вертикальную автопрокрутку, защиту клика и кнопки `⋮`) в `BoardsPage`, расширить меню карточки `⋮` в `BoardColumns` пунктами «Переместить» и «Копировать» и реализовать `CardTransferDialog` в режимах `move` / `copy` с покрытием BLoC/widget-тестами.

### `T-41` — E2E `integration_test` для DnD досок, переноса и копирования карточек (`v1.4.0`)
* **Читать:** `openspec/specs/kanban/{boards,cards}.md`.
* **Сделать:** добавить сквозной e2e-сценарий в `integration_test/app_test.dart` (перетаскивание досок на `/boards`, перенос карточки на другую доску, копирование карточки в ту же колонку и на другую доску с сохранением цвета/описания, перезапуск приложения).

### `T-42` — Синхронизация руководств, скриншотов, диаграмм, `CHANGELOG.md` и `.pdf` для `v1.4.0`
* **Читать:** `AGENTS.md`, `openspec/changes/board-dnd-and-card-move-copy.md`.
* **Сделать:** обновить `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, руководства пользователя и разработчика (`.md` + `.pdf`), `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart` (22 скриншота) и выполнить `./tool/build_docs.sh --with-screenshots`.
* **Проверка:**
  `dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool && dart run build_runner build && git diff --exit-code lib/ test/ && dart analyze && flutter test --coverage && dbus-run-session -- /home/alex/flutter/bin/flutter test -d linux integration_test/ && ./tool/build_docs.sh --with-screenshots`

---

## Этап 9. Виртуальная доска «Сегодня» и настройка рабочего пространства (`v1.5.0`)

### `T-43` — Change proposal и синхронизация OpenSpec (`v1.5.0`)
* **Сделать:** оформить `openspec/changes/today-board.md` и синхронизировать `openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/auth/spec.md`, `openspec/specs/settings/spec.md`, `openspec/specs/kanban/{boards,lists,cards}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`.

### `T-44` — Схема БД `v5` (`user_settings`), миграции `v1..v4 → v5`, `drift_schema_v5.json` и `SqliteBackupRestorer`
* **Сделать:** поднять версию в `pubspec.yaml` (`1.5.0+9`) и `AppInfo` (`1.5.0`), добавить `UserSettingsTable`, поднять `AppDatabase.latestSchemaVersion = 5`, реализовать `onUpgrade (from < 5 && to >= 5)`, обновить `_validateDesksSchema` в `SqliteBackupRestorer`, снять `drift_schema_v5.json` и покрыть `SchemaVerifier` (`v1..v4 → v5`), `startup_test.dart` и `sqlite_backup_restorer_test.dart`.

### `T-45` — Domain, Infrastructure и Application для `UserPreferences` и `TodayBoard`
* **Сделать:** реализовать `UserPreferences`, `SettingsFailure`, `IUserPreferencesRepository`, `SettingsDao` (`watchUserSettings`/`loadUserSettings`/`saveShowTodayBoard`), `SqliteUserPreferencesRepository`, `UserPreferencesService`, `TodayBoard` / `TodayBoardRules`, `IKanbanRepository.watchTodayBoard`, `KanbanDao.watchTodaySnapshot`, `TodayBoardService` и unit/infra-тесты.

### `T-46` — Presentation (`/settings`, `/boards`, `/boards/today`, `GoRouter`)
* **Сделать:** добавить переключатель «Формировать список Сегодня» на `/settings` (`UserPreferencesCubit`), красную системную плитку «Сегодня» без меню `⋮` и DnD на `/boards` (`BoardsBloc`, `BoardsPage`), экран `/boards/today` (`TodayBoardBloc`, `TodayBoardPage`, `TodayBoardColumns`, `CardPreviewDialog`) и приоритетный маршрут `/boards/today` в `GoRouter`, покрыть BLoC/widget/router-тестами.

### `T-47` — Сквозной E2E `integration_test` для виртуальной доски «Сегодня» (`v1.5.0`)
* **Сделать:** добавить сквозной сценарий в `integration_test/app_test.dart` (настройка в `/settings`, плитка на `/boards`, пустое и заполненное состояние `/boards/today`, отсутствие меню карточки и доски «Сегодня» в переносе/копировании, реактивность, перезапуск, отключение).

### `T-48` — Синхронизация документации, диаграмм, скриншотов, `CHANGELOG.md` и `.pdf` для `v1.5.0`
* **Сделать:** обновить `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, руководства пользователя и разработчика (`.md` + `.pdf`), `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart` и выполнить `./tool/build_docs.sh --with-screenshots`.

---

## Этап 10. Вложенные чек-листы для карточек (`v1.6.0`)

### `T-49` — Change proposal и синхронизация OpenSpec для вложенных чек-листов карточек (`v1.6.0`)
* **Сделать:** оформить `openspec/changes/card-checklists.md` и синхронизировать `openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/kanban/{cards,boards,ordering}.md`, `openspec/specs/settings/spec.md`, `openspec/fixtures/validation_vectors.json`, `openspec/platforms/{linux_flutter,web_symfony}.md`.

### `T-50` — Схема БД `v6` (`card_checklist_items`), миграции `v1..v5 → v6`, `drift_schema_v6.json`, `SchemaVerifier` и `SqliteBackupRestorer`
* **Сделать:** поднять версию `pubspec.yaml` (`1.6.0+10`) и `AppInfo` (`1.6.0`), добавить `CardChecklistItems`, поднять `AppDatabase.latestSchemaVersion = 6`, реализовать `onUpgrade (from < 6 && to >= 6)`, обновить `_validateDesksSchema` в `SqliteBackupRestorer`, снять `drift_schema_v6.json` и покрыть `SchemaVerifier` (`v1..v5 → v6`), `app_database_test.dart`, `sqlite_backup_restorer_test.dart`.

### `T-51` — Domain, Infrastructure и Application для чек-листов карточек
* **Сделать:** реализовать `ChecklistItemTitle`, `ChecklistItem`, `ChecklistProgress`, расширение `KanbanCard` / `KanbanFailure` / `IKanbanRepository`, `KanbanDao` (включив `card_checklist_items` в `readsFrom` для `watchBoardSnapshot` и `watchTodaySnapshot`), `SqliteKanbanRepository` (включая `copyCard` и защиту от IDOR) и `BoardDetailService` по TDD.

### `T-52` — Presentation (`CardChecklistBadge`, `CardChecklistCubit`, `EditCardDialog`, `CardPreviewDialog`) и widget-тесты
* **Сделать:** реализовать `CardChecklistBadge` на `/boards/:boardId` и `/boards/today`, `CardChecklistCubit`, интерактивный чек-лист с зачёркиванием и мгновенным пересчётом прогресса в `EditCardDialog`, read-only чек-лист в `CardPreviewDialog`, обновить маппер ошибок и `BoardDetailBloc`, покрыть BLoC- и widget-тестами.

### `T-53` — Сквозной E2E `integration_test` для вложенных чек-листов (`v1.6.0`)
* **Сделать:** добавить сквозной сценарий в `integration_test/app_test.dart` (создание карточки, добавление/отметка/снятие/редактирование/удаление пунктов, проверка `TextDecoration.lineThrough` и прогресса на плитке и в диалоге на лету, `/boards/today` и read-only превью, копирование и перенос карточки, перезапуск приложения).

### `T-54` — Синхронизация руководств, диаграмм, скриншотов, `CHANGELOG.md` и `.pdf` для `v1.6.0`
* **Сделать:** обновить `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, руководства пользователя и разработчика (`.md` + `.pdf`), `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart` и выполнить `./tool/build_docs.sh --with-screenshots`.

---

## Этап 11. Чек-лист при создании карточки, DnD пунктов и макет диалогов (`v1.7.0`)

### `T-55` — Change proposal и синхронизация OpenSpec (`v1.7.0`)
* **Сделать:** оформить `openspec/changes/checklist-create-reorder-and-dialog-layout.md` и синхронизировать `openspec/specs/{use_cases}.md`, `openspec/specs/kanban/{cards,boards,ordering}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`.

### `T-56` — Версия `1.7.0+11`, Domain, Infrastructure и Application (`ChecklistItemDraft`, `createCard` с чек-листом, `reorderChecklistItems`)
* **Сделать:** поднять версию до `1.7.0+11` при неизменной `schemaVersion = 6`, добавить `ChecklistItemDraft`, `ChecklistItemInput`, расширить `createCard` (атомарно в одной SQLite-транзакции с валидацией до транзакции) и реализовать `reorderChecklistItems` (с `PositionCalculator`, `< 0.001` перенумерацией, no-op и защитой от IDOR) в `IKanbanRepository`, `SqliteKanbanRepository` и `BoardDetailService`, покрыв тестами.

### `T-57` — Presentation (`CardChecklistSection`, `CreateCardDialog`, `EditCardDialog`, `CardPreviewDialog`) и widget-тесты
* **Сделать:** вынести компактный переиспользуемый `CardChecklistSection` (шаг `2 px`, `Checkbox` `shrinkWrap`, кнопки `26×26`, ручка DnD `Icons.drag_indicator` + полосы вставки, автоперенос слов), расширить `CardChecklistCubit` (`draft()`, `reorderItem`), перевести `CreateCardDialog` на `Dialog`, ограничить ширину диалогов карточки `<= 50%` ширины экрана (`cardDialogMaxWidth`), настроить автоперенос в полях без `\n` по `Enter` в заголовке и покрыть cubit/widget-тестами.

### `T-58` — Сквозной E2E `integration_test` (`v1.7.0`)
* **Сделать:** расширить E2E-сценарий в `integration_test/app_test.dart` (создание карточки сразу с чек-листом и локальной перестановкой, DnD пунктов в `EditCardDialog`, ширина диалогов `<= 50%`, read-only порядок на `/boards/today`, перезапуск приложения).

### `T-59` — Синхронизация руководств, диаграмм, скриншотов, `CHANGELOG.md` и `.pdf` для `v1.7.0`
* **Сделать:** обновить `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, руководства пользователя и разработчика (`.md` + `.pdf`), `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart` и выполнить `./tool/build_docs.sh --with-screenshots`.
