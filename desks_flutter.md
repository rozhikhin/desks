# Архитектура и пошаговая реализация Desks на Flutter

Локальное десктопное приложение-канбан для **Ubuntu Desktop**. Проект строится на пересечении четырёх методологий:

1. **SDD (Specification-Driven Development / OpenSpec)** — спецификации в `openspec/` являются единственным источником правды (SSOT) для продуктовых правил, валидации, алгоритмов и текстов UI.
2. **DDD (Domain-Driven Design)** — разделение бизнес-логики и инфраструктуры.
3. **TDD (Test-Driven Development)** — цикл Red-Green-Refactor.
4. **Style Guide (Effective Dart)** — стандарты кодирования и статический анализ.

Этот документ фиксирует техническую архитектуру, стек, контракты слоёв, схему БД, Style Guide, стратегию TDD и поэтапный план реализации. Продуктовые правила, границы MVP, палитра цветов, формулы валидации, сценарии и дословные русские тексты задаются только в `openspec/project.md` и `openspec/specs/` без дублирования здесь.

---

## 1. SDD (OpenSpec) как единый источник правды

Код фичи пишется после спецификации в `openspec/`:

```text
openspec/
├── project.md                 # Продуктовый устав, границы MVP, правила переносимости
├── tasks.md                   # Разбивка Этапов 0–7 (T-01…T-36) с командами проверки
├── roadmap.md                 # Запланированные Post-MVP инициативы (не действующий контракт)
├── changes/                   # Предложения об изменении принятых контрактов
├── fixtures/                  # Кросс-стековые тест-векторы (validation_vectors.json, ordering_vectors.json)
├── platforms/
│   ├── linux_flutter.md       # Платформенный профиль Ubuntu Desktop / Flutter / SQLite / Keyring
│   └── web_symfony.md         # Целевой веб-профиль PHP Symfony / Doctrine / PostgreSQL
└── specs/
    ├── use_cases.md           # Переносимые контракты команд/запросов и маппинг ошибок
    ├── data_model.md          # ER-диаграмма и портативный SQL-контракт
    ├── auth/
    │   └── spec.md            # Регистрация, вход, сессия, выход, редиректы, тексты и ошибки Auth
    ├── kanban/
    │   ├── ordering.md        # Инвариант position > 0, формулы позиций, перенумерация
    │   ├── boards.md          # Доски, палитра, виртуальная доска «Сегодня», диалоги, удаление на /boards и /boards/:boardId
    │   ├── lists.md           # Колонки, перестановка, правила владения, диалоги
    │   └── cards.md           # Карточки, превью описания, диалоги, перетаскивание
    └── settings/
        └── spec.md            # Главное меню, «О программе», ссылка на документацию, /settings (рабочее пространство, бэкап, восстановление)
```

Изменения уже принятых контрактов оформляются в `openspec/changes/` до правки кода и затем синхронизируются с `openspec/project.md`, `openspec/specs/` и соответствующим `openspec/platforms/*.md`.

---

## 2. Технологический стек

* **Фреймворк:** Flutter (`>=3.50.0 <4.0.0`) с поддержкой Linux desktop, Dart 3, Null Safety.
* **Локализация:** SDK-зависимость `flutter_localizations` с `Locale('ru')` и делегатами Material/Widgets/Cupertino в `MaterialApp.router`.
* **Типографика и шрифт:** локально встроенный статический шрифт **Golos Text** (`assets/fonts/GolosText-{Regular,Medium,SemiBold,Bold}.ttf`, `en` + `ru`, лицензия SIL OFL 1.1 в `assets/fonts/OFL-GolosText.txt`, регистрация в `pubspec.yaml` и `LicenseRegistry`, без `google_fonts`) и откалиброванная десктопная иерархия в `AppTheme.light()`.
* **Linux-идентификаторы и пути:** заданы в `openspec/platforms/linux_flutter.md` (`ru.itwk.desks` / `.dev`, `BINARY_NAME = desks`, каталоги XDG Data/State и ключ GNOME Keyring).
* **База данных:** `drift` (с нативным `libsqlite3.so` из Native Assets hook `sqlite3`), путь через `path_provider` (`<applicationSupport>/app.db`) и `path`.
* **State management:** `flutter_bloc` + `bloc_concurrency` (`sequential()` для последовательной обработки перемещений в `BoardsBloc` и `BoardDetailBloc`) + `bloc_test`.
* **Ошибки:** `fpdart` (`Either<Failure, Success>`, `Option`, `Unit`).
* **Иммутабельность:** `freezed` (`json_serializable` не используется).
* **DI:** `get_it` с ручной регистрацией зависимостей (`injectable` не используется).
* **Пароли:** `cryptography` (`Pbkdf2` + `Hmac.sha256()`, 100 000 итераций, соль 16 байт, хеш 32 байта, сравнение за постоянное время). Вычисление и проверка выполняются вне UI-изолята через `Isolate.run(...)`.
* **Сессия:** `flutter_secure_storage` (`libsecret` / GNOME Keyring).
* **Навигация:** `go_router` с редиректом по `AuthBloc` и fallback для неизвестных маршрутов.
* **Идентификаторы:** `uuid` (UUID v4).
* **Тесты:** `flutter_test`, `mocktail`, `bloc_test`, `integration_test`.
* **Линтинг:** `very_good_analysis`.

Системные пакеты для сборки на Ubuntu, помимо обычного Flutter desktop toolchain: `libsecret-1-dev` (для `.deb`-упаковки также `binutils` и `dpkg`).

---

## 3. Архитектура по DDD

Проект разделён на ограниченные контексты, внутри каждого — четыре слоя.

### Контексты

1. **`auth`** — регистрация, вход, выход, восстановление сессии при старте.
2. **`kanban`** — доски, колонки, карточки, вложенные чек-листы подзадач и прогресс, порядок, перетаскивание, перенос/копирование, виртуальная доска «Сегодня».
3. **`settings`** — главное меню приложения, диалог «О программе», переход к документации на GitHub, экран `/settings`, персональные настройки рабочего пространства (`user_settings`), хранение настроек резервного копирования, выполнение ручного/стартового бэкапа SQLite с политикой срока хранения и безопасное восстановление БД из резервной копии (на `/settings` и на `DatabaseFatalErrorApp`).
4. **`core`** — `UniqueId`, базовые ошибки, метаданные `AppInfo`, нативный GTK3-канал `ru.itwk.desks/desktop` (`openUrl`, `pickDirectory`, `pickBackupFile`), bootstrap/база, `AppReloadController`, роутер, тема.

### Слои

1. **Domain.** Не зависит от Flutter и SQLite. Допустимы `fpdart` и `freezed`.
   * Value Objects: `EmailAddress`, `Password`, `BoardTitle`, `ListTitle`, `CardTitle`, `CardDescription`, `ChecklistItemTitle` (`trim`, `1..200`), `BoardColor`, `Position` (`isFinite && > 0`), `BackupDirectoryPath`, `BackupFilePath`, `RetentionDays` (`1..3650`). Длины строк считаются по `String.length`. `UniqueId.fromUniqueString` возвращает `Either<ValueFailure, UniqueId>`, остальные Value Objects наследуют `ValueObject<T>` и инкапсулируют результат валидации в поле `Either<ValueFailure, T> value` (`Password` маскирует `failedValue: '***'` и `toString()`).
   * Сущности и агрегаты: `User`, `Board` (с `position`), `BoardList`, `KanbanCard` (со списком `checklistItems` и производным `checklistProgress`), `ChecklistItem`, `ChecklistProgress`, `BoardDetail`, `BoardWithLists`, `TodayBoard`, `TodayBoardColumn`, `UserPreferences`, `BackupSettings`, `BackupResult`, `RestoreResult`, а также чистые доменные политики `TodayBoardRules` и `BackupFilenamePolicy`.
   * Репозитории и порты: `IAuthRepository`, `IKanbanRepository`, `IUserPreferencesRepository`, `IBackupSettingsRepository`, `IBackupExecutor`, `IBackupRestorer` (и `UnconfiguredBackupRestorer`), результат `Either<Failure, T>` и потоки `Stream<Either<Failure, T>>`.
   * Ошибки: `AuthFailure`, `KanbanFailure` (включая `emptyChecklistItemTitle`, `checklistItemTitleTooLong`, `checklistItemNotFound`), `SettingsFailure`, `BackupFailure`.
2. **Application.** Связные сервисы (`AuthService`, `BoardsService`, `BoardDetailService`, `TodayBoardService`, `UserPreferencesService`, `BackupService`) собирают value objects и вызывают порты/репозитории. Метод соответствует одному сценарию; отдельный класс на каждый метод не создаётся; слой не импортирует `infrastructure/`.
3. **Infrastructure.** Drift DAOs (`UsersDao`, `KanbanDao`, `SettingsDao`), `DatabaseBootstrap`, `AppReloadController` (независимый от feature-слоёв, получает колбэки DI из `createAppReloadController` в `injection.dart`), `FlutterSecureStorage`, `PasswordHasher` (через `Isolate.run`), `SqliteBackupExecutor` (SQLite Online Backup API + `PRAGMA quick_check` + retention cleanup в `Isolate.run`), `SqliteBackupRestorer` (проверка схемы/триггеров/FK, жёстких ссылок и staging в `Isolate.run`, фоновая миграция `v1..v5 → v6` через `NativeDatabase.createInBackground`, защитная копия `pre-restore` строго через `readOnly` или побайтово вместе с sidecars, блокировка `FileLock.exclusive` и атомарный swap с откатом), `MethodChannelDesktopPlatform`, мапперы, реализации репозиториев (`SqliteAuthRepository`, `SqliteKanbanRepository`, `SqliteUserPreferencesRepository`, `SqliteBackupSettingsRepository`). Исключения базы и хранилища переводятся в типизированные `Failure`.
4. **Presentation.** BLoC / Cubit вызывают только application-сервисы. В `build()` нет бизнес-логики и побочных эффектов (`SnackBar` и навигация управляются через слушатели и посткадровые колбэки). Presentation отображает типизированный `Failure` 1-в-1 русской строкой из `openspec/specs/` без парсинга текстов исключений. `FatalRestoreCard` изолирован в `features/settings/presentation/`, чтобы `DatabaseFatalErrorApp` оставался в `core/` без циклических импортов. В `TextField` не используется `maxLength`; во время async-операций кнопки отправки блокируются. Для чек-листов используется переиспользуемая компактная секция `CardChecklistSection` под управлением `CardChecklistCubit` (мгновенное автосохранение и DnD-перестановка в `EditCardDialog`, локальный черновик `CardChecklistCubit.draft()` в `CreateCardDialog`), для переноса и копирования карточек — `CardTransferDialog`, для read-only просмотра на «Сегодня» — `CardPreviewDialog`, для бейджа прогресса на плитках — `CardChecklistBadge`. Все диалоги карточки (`CreateCardDialog`, `EditCardDialog`, `CardPreviewDialog`) ограничиваются по ширине через `cardDialogMaxWidth` (`<= 50%` ширины экрана приложения при ширине `>= 640 px`) с автопереносом слов.

### Контракты Application-слоя и `IKanbanRepository`

`AuthService` (сериализует операции с сессией и публикует её изменения):

* `Stream<SessionChange> get sessionChanges` — broadcast-поток завершённых мутаций сессии (`authenticated`, `unauthenticated`, `registrationPersistenceFailed`), на который подписан `AuthBloc`
* `register({required String email, required String password, required String confirmPassword})` -> `Future<Either<AuthFailure, User>>`
* `login({required String email, required String password})` -> `Future<Either<AuthFailure, User>>`
* `getCurrentUser()` -> `Future<Either<AuthFailure, Option<User>>>`
* `logout()` -> `Future<Either<AuthFailure, Unit>>`
* `dispose()` -> `Future<void>` (закрывает `sessionChanges` при сбросе DI)

`BoardsService` + `UserPreferencesService` / `TodayBoardService` (в `BoardsBloc` и `TodayBoardBloc` потоки объединяются через чистый хелпер `watchPairedStreams`, а ошибка чтения настроек отображается в UI через `SettingsFailure` без молчаливого редиректа с `/boards/today`); в `KanbanDao.watchTodaySnapshot` предварительно отбираются колонки по `TodayBoardRules.isInProgressListTitle` и читаются только их карточки (`findCardsByListIds`):

* `watchBoards(UniqueId ownerId)` -> `Stream<Either<KanbanFailure, List<Board>>>` (возвращает только реальные пользовательские доски без виртуальной «Сегодня»)
* `createBoard({required UniqueId ownerId, required String title, required String colorHex})` -> `Future<Either<KanbanFailure, Board>>` (вставляет в начало с `targetIndex = 0`)
* `renameBoard({required UniqueId ownerId, required UniqueId boardId, required String title})` -> `Future<Either<KanbanFailure, Unit>>`
* `updateBoardColor({required UniqueId ownerId, required UniqueId boardId, required String colorHex})` -> `Future<Either<KanbanFailure, Unit>>`
* `reorderBoards({required UniqueId ownerId, required UniqueId boardId, required int targetIndex})` -> `Future<Either<KanbanFailure, Unit>>`
* `deleteBoard({required UniqueId ownerId, required UniqueId boardId})` -> `Future<Either<KanbanFailure, Unit>>`

`TodayBoardService`:

* `watchTodayBoard(UniqueId ownerId)` -> `Stream<Either<KanbanFailure, TodayBoard>>` (реактивная проекция карточек из колонок `title.trim().toLowerCase() == 'в работе'` строго для `ownerId`, сгруппированная по реальным доскам в порядке `position ASC, id ASC`, с объединением нескольких одноимённых колонок доски и скрытием досок с 0 таких карточек)

`UserPreferencesService`:

* `watchPreferences(UniqueId userId)` -> `Stream<Either<SettingsFailure, UserPreferences>>`
* `setShowTodayBoard({required UniqueId userId, required bool enabled})` -> `Future<Either<SettingsFailure, Unit>>`

`BoardDetailService` и соответствующие транзакционные методы `IKanbanRepository`:

* `watchBoard({required UniqueId ownerId, required UniqueId boardId})` -> `Stream<Either<KanbanFailure, BoardDetail>>` (если доска отсутствует или чужая — эмитит `Left(KanbanFailure.boardNotFound)`; при сбое БД — `Left(KanbanFailure.databaseFailure)`)
* `listBoardsWithLists(UniqueId ownerId)` -> `Future<Either<KanbanFailure, List<BoardWithLists>>>` (только реальные доски пользователя, без виртуальной «Сегодня»)
* `createList({required UniqueId ownerId, required UniqueId boardId, required String title})` -> `Future<Either<KanbanFailure, BoardList>>`
* `renameList({required UniqueId ownerId, required UniqueId boardId, required UniqueId listId, required String title})` -> `Future<Either<KanbanFailure, Unit>>`
* `updateListColor({required UniqueId ownerId, required UniqueId boardId, required UniqueId listId, required String? colorHex})` -> `Future<Either<KanbanFailure, Unit>>`
* `deleteList({required UniqueId ownerId, required UniqueId boardId, required UniqueId listId})` -> `Future<Either<KanbanFailure, Unit>>`
* `reorderLists({required UniqueId ownerId, required UniqueId boardId, required UniqueId listId, required int targetIndex})` -> `Future<Either<KanbanFailure, Unit>>`
* `createCard({required UniqueId ownerId, required UniqueId boardId, required UniqueId listId, required String title, required String description, List<ChecklistItemDraft> checklistItems = const []})` -> `Future<Either<KanbanFailure, KanbanCard>>`
* `updateCard({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required String title, required String description})` -> `Future<Either<KanbanFailure, Unit>>`
* `updateCardColor({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required String? colorHex})` -> `Future<Either<KanbanFailure, Unit>>`
* `deleteCard({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId})` -> `Future<Either<KanbanFailure, Unit>>`
* `moveCard({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required UniqueId targetListId, required int targetIndex})` -> `Future<Either<KanbanFailure, Unit>>`
* `moveCardToBoard({required UniqueId ownerId, required UniqueId sourceBoardId, required UniqueId cardId, required UniqueId targetBoardId, required UniqueId targetListId})` -> `Future<Either<KanbanFailure, Unit>>`
* `copyCard({required UniqueId ownerId, required UniqueId sourceBoardId, required UniqueId cardId, required UniqueId targetBoardId, required UniqueId targetListId})` -> `Future<Either<KanbanFailure, KanbanCard>>` (копирует карточку и все пункты её чек-листа в одной SQLite-транзакции)
* `addChecklistItem({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required String title})` -> `Future<Either<KanbanFailure, ChecklistItem>>`
* `toggleChecklistItem({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required UniqueId itemId, required bool isCompleted})` -> `Future<Either<KanbanFailure, Unit>>`
* `updateChecklistItemTitle({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required UniqueId itemId, required String title})` -> `Future<Either<KanbanFailure, Unit>>`
* `deleteChecklistItem({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required UniqueId itemId})` -> `Future<Either<KanbanFailure, Unit>>`
* `reorderChecklistItems({required UniqueId ownerId, required UniqueId boardId, required UniqueId cardId, required UniqueId itemId, required int targetIndex})` -> `Future<Either<KanbanFailure, Unit>>`

Инварианты `IKanbanRepository`:

* `reorderBoards`, `reorderLists`, `moveCard` и `reorderChecklistItems` принимают `targetIndex` (не предвычисленный `position` из UI): чтение актуальных соседей без переносимого элемента, проверка зазора `< 0.001`, перенумерация (всех элементов контейнера, **кроме переносимого**, с последующим пересчётом позиции переносимого) и запись выполняются в одной SQLite-транзакции (детали — в `openspec/specs/kanban/ordering.md`). `createBoard`, `createCard` (для каждого начального пункта чек-листа — `1024.0, 2048.0, ...` в одной транзакции с карточкой), `moveCardToBoard`, `copyCard` и `addChecklistItem` используют тот же `PositionCalculator` внутри SQLite-транзакции.
* Матрица ошибок владения единая во всех операциях: чужая или отсутствующая доска (`boardId`) -> `boardNotFound`; отсутствующая или принадлежащая другой доске колонка (`listId` / `targetListId`) -> `listNotFound`; отсутствующая или не принадлежащая доске карточка (`cardId`) -> `cardNotFound`; отсутствующий или не принадлежащий карточке пункт (`itemId`) -> `checklistItemNotFound`.
* `KanbanDao.watchBoardSnapshot` и `KanbanDao.watchTodaySnapshot` включают `cardChecklistItems` в `readsFrom` и пакетно догружают пункты через `findChecklistItemsByCardIds` (включая чанки по 500 UUID).

`BackupService` (сериализует операции резервного копирования и восстановления и публикует `statusStream`):

* `Stream<BackupRunStatus> get statusStream` / `BackupRunStatus get currentStatus` — состояние последнего запуска (`idle`, `running`, `succeeded`, `failed` с триггером `manual` или `startup`)
* `bool get isRunning` / `bool get isRestoring` — взаимное исключение операций бэкапа и восстановления
* `loadSettings()` -> `Future<Either<BackupFailure, BackupSettings>>`
* `saveSettings({required bool isEnabled, required String directoryPath, required bool backupOnStartup, required String retentionDaysInput})` -> `Future<Either<BackupFailure, BackupSettings>>`
* `runManualBackup()` -> `Future<Either<BackupFailure, BackupResult>>` (возвращает `backupDisabled`, если главный чекбокс снят)
* `runStartupBackupIfEnabled()` -> `Future<Either<BackupFailure, Option<BackupResult>>>` (запускается в фоне из `main.dart` только при `isEnabled && backupOnStartup`)
* `validateRestoreFilePath(String raw)` -> `Either<BackupFailure, BackupFilePath>`
* `restoreFromBackup(String backupFilePath)` -> `Future<Either<BackupFailure, RestoreResult>>`
* `dispose()` -> `Future<void>`

### Структура папок

```text
assets/
└── fonts/                     # GolosText-{Regular,Medium,SemiBold,Bold}.ttf (static) + OFL-GolosText.txt
lib/
├── main.dart
├── app.dart                   # DesksApp (AppReloadHost, MultiRepositoryProvider, AuthBloc, MaterialApp.router)
├── core/
│   ├── config/                # AppInfo (версия из pubspec.yaml, GitHub URL документации)
│   ├── di/
│   ├── database/              # DatabaseBootstrap, AppReloadController, AppDatabase (Drift v6), таблицы, фатальный экран
│   ├── domain/                # ValueObject, UniqueId, Failure
│   ├── logging/               # AppLogger (ротация в XDG state и редактирование секретов)
│   ├── platform/              # IExternalUrlLauncher, IDirectoryPicker, IBackupFilePicker, MethodChannelDesktopPlatform
│   ├── router/                # GoRouter, редирект по AuthBloc, /boards/today, fallback неизвестных маршрутов
│   ├── streams/               # watchPairedStreams (синхронизация первого снимка двух потоков для BLoC)
│   └── theme/                 # AppTheme.light() (GolosText, десктопная типографика) и registerLicenses()
├── features/
│   ├── auth/
│   │   ├── domain/
│   │   ├── application/
│   │   ├── infrastructure/    # UsersDao, PasswordHasher (Isolate.run), SqliteAuthRepository
│   │   └── presentation/      # AuthBloc, LoginFormCubit, RegisterFormCubit, pages
│   ├── kanban/
│   │   ├── domain/            # Board, BoardList, KanbanCard, ChecklistItemTitle, ChecklistItem, ChecklistItemDraft, ChecklistProgress, BoardDetail, BoardWithLists, TodayBoard, TodayBoardRules, IKanbanRepository
│   │   ├── application/       # BoardsService, BoardDetailService (+ChecklistItemInput), TodayBoardService
│   │   ├── infrastructure/    # KanbanDao, мапперы, SqliteKanbanRepository
│   │   └── presentation/      # BoardsBloc (sequential), BoardDetailBloc (sequential), CardChecklistCubit, TodayBoardBloc, TodayBoardPage, CardChecklistBadge, ChecklistProgressHeader, CardChecklistSection, CardFormDialogScaffold, CreateCardDialog, EditCardDialog, CardPreviewDialog, cardDialogMaxWidth, DialogActionCubit, ColorPickerDialog, CardTransferDialog
│   └── settings/
│       ├── domain/            # UserPreferences, SettingsFailure, IUserPreferencesRepository, BackupDirectoryPath, BackupFilePath, RetentionDays, BackupSettings, BackupResult, RestoreResult, BackupFilenamePolicy, BackupFailure, IBackupRestorer
│       ├── application/       # BackupService (manual/startup backup + restore, statusStream), UserPreferencesService
│       ├── infrastructure/    # SettingsDao, SqliteUserPreferencesRepository, SqliteBackupSettingsRepository, SqliteBackupExecutor, SqliteBackupRestorer
│       └── presentation/      # UserPreferencesCubit, BackupSettingsCubit, SettingsPage, RestoreConfirmDialog, FatalRestoreCard, AppMenuButton, AboutAppDialog, failure mappers
drift_schemas/                 # Снимки схемы Drift (drift_schema_v1.json .. v6.json) для SchemaVerifier
test/
├── core/
└── features/
    ├── auth/
    ├── kanban/
    └── settings/
```

Импорты только вида `package:desks/...`.

### Сессия, `AuthBloc` и роутер

`AuthBloc` имеет три `freezed`-состояния:

* `unknown` — стартовая проверка сессии;
* `authenticated(User user, {bool isLoggingOut = false, AuthFailure? failure})` — при нажатии «Выйти» блок переходит в `isLoggingOut: true, failure: null` (кнопка блокируется), а при сбое удаления ключа возвращается в `isLoggingOut: false, failure: AuthFailure.storageFailure` (гарантирует доставку повторной ошибки без дедупликации `freezed`);
* `unauthenticated({AuthFailure? failure})` — используется для стартовых ошибок (`storageReadFailure`, `databaseFailure`, `storageFailure` при сбое удаления осиротевшего ключа) и для `registrationSessionFailure`.

При частичном успехе регистрации (пользователь сохранён в SQLite, но запись `current_user_id` в Keyring упала) `AuthService.register` возвращает `Left(AuthFailure.registrationSessionFailure)`, `AuthBloc` переходит в `unauthenticated(failure: AuthFailure.registrationSessionFailure)`, а presentation на `/register` явно вызывает `context.go('/login')` (так как оба маршрута гостевые и автоматический redirect `GoRouter` не сработает). Экран `/login` показывает сообщение и сбрасывает его при следующей попытке входа или переходе на `/register`.

| Маршрут | Экран | Кто попадает / основные действия |
| --- | --- | --- |
| `/splash` | ожидание проверки сессии | состояние `unknown` |
| `/login` | вход | неавторизованный; email, пароль, переход на `/register` |
| `/register` | регистрация | неавторизованный; email, пароль, повтор пароля |
| `/boards` | список досок | авторизованный; сетка досок (и опциональная красная системная плитка «Сегодня» первой без меню/DnD), создание/переименование/перестановка/удаление пользовательских досок, «Выйти», меню |
| `/boards/today` | виртуальная доска «Сегодня» | авторизованный (при включённой настройке; иначе редирект на `/boards`); read-only проекция карточек из колонок «В работе» по всем доскам пользователя, просмотр карточки (`CardPreviewDialog`) и переход к исходной доске |
| `/boards/:boardId` | канбан-доска | авторизованный; меню открытой доски в `AppBar` (переименование, цвет, удаление), горизонтальные колонки с меню и цветом, карточки на всю ширину с меню и цветом, CRUD и DnD |
| `/settings` | настройки | авторизованный; раздел «Рабочее пространство» («Формировать список Сегодня»), раздел «Резервное копирование» и раздел «Восстановление из резервной копии» |

Редиректы (включая неизвестные маршруты) и все сценарии Auth заданы в `openspec/specs/auth/spec.md`. Чужая или отсутствующая доска на `/boards/:boardId` (или удаление открытой доски) возвращает пользователя на `/boards`.

---

## 4. Схема базы данных и bootstrap

Drift, внешние ключи включены (`PRAGMA foreign_keys = ON`).

```sql
CREATE TABLE users (
    id TEXT PRIMARY KEY,
    email TEXT NOT NULL UNIQUE COLLATE NOCASE,
    password_hash TEXT NOT NULL,
    created_at INTEGER NOT NULL
);

CREATE TABLE boards (
    id TEXT PRIMARY KEY,
    owner_id TEXT NOT NULL,
    title TEXT NOT NULL,
    color_hex TEXT NOT NULL,
    position REAL NOT NULL DEFAULT 1024.0,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE board_lists (
    id TEXT PRIMARY KEY,
    board_id TEXT NOT NULL,
    title TEXT NOT NULL,
    position REAL NOT NULL,
    color_hex TEXT,
    FOREIGN KEY (board_id) REFERENCES boards(id) ON DELETE CASCADE
);

CREATE TABLE cards (
    id TEXT PRIMARY KEY,
    list_id TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    position REAL NOT NULL,
    color_hex TEXT,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (list_id) REFERENCES board_lists(id) ON DELETE CASCADE
);

CREATE TABLE card_checklist_items (
    id TEXT PRIMARY KEY,
    card_id TEXT NOT NULL,
    title TEXT NOT NULL,
    is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
    position REAL NOT NULL CHECK (position > 0),
    FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE
);

CREATE INDEX idx_boards_owner_pos ON boards(owner_id, position, id);
CREATE INDEX idx_lists_board_pos ON board_lists(board_id, position);
CREATE INDEX idx_cards_list_pos ON cards(list_id, position);
CREATE INDEX idx_checklist_items_card_pos
    ON card_checklist_items(card_id, position, id);

CREATE TABLE backup_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    is_enabled INTEGER NOT NULL DEFAULT 0 CHECK (is_enabled IN (0, 1)),
    directory_path TEXT NOT NULL DEFAULT '',
    backup_on_startup INTEGER NOT NULL DEFAULT 0 CHECK (backup_on_startup IN (0, 1)),
    retention_days INTEGER NOT NULL DEFAULT 30 CHECK (retention_days >= 1 AND retention_days <= 3650)
);

CREATE TABLE user_settings (
    user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    show_today_board INTEGER NOT NULL DEFAULT 0 CHECK (show_today_board IN (0, 1))
);
```

Сортировки: доски, списки, карточки и пункты чек-листов — `ORDER BY position ASC, id ASC`. Ограничения `UNIQUE` на `position` нет.

### Bootstrap-фаза `AppDatabase` (до монтирования `GoRouter`)

Поскольку SQLite обнаруживает повреждение страниц лениво, а Drift запускает `onUpgrade` внутри транзакции, инициализация выделена в `DatabaseBootstrap` и выполняется до `runApp` / монтирования `GoRouter`:

1. **Проверка целостности и crash-recovery:** если файл `app.db` существует, проверяется `lengthSync() > 0`, файл открывается в `OpenMode.readWrite` (чтобы SQLite выполнил штатный crash-recovery горячего `-journal` или WAL/`-wal`/`-shm`), выполняется `PRAGMA quick_check`, после чего соединение сразу переводится в `PRAGMA query_only = ON`. Операционные ошибки и блокировки (`SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_CANTOPEN`, `SQLITE_READONLY*`, `SQLITE_PERM`, `SQLITE_IOERR`) классифицируются как `openFailed`, а `SQLITE_CORRUPT`/`SQLITE_NOTADB` и невалидный ответ `quick_check` — как `corruptedDatabase`. При любой ошибке — запись в `AppLogger` и показ информативного экрана «Не удалось открыть данные» (с причиной, путями к `app.db` и логу и подтверждением, что файл не изменён) без намеренного изменения `app.db`.
2. **Проверка версии схемы:** чтение `PRAGMA user_version` до запуска транзакции Drift. Непустая существующая база с `user_version <= 0` отклоняется как `corruptedDatabase`.
3. **Атомарный pre-migration backup:** если `0 < user_version < targetSchemaVersion` (`targetSchemaVersion` по умолчанию равен `AppDatabase.latestSchemaVersion`):
   * если файл `app.db.pre-migration-v<from>` уже существует при активном маркере `app.db.migration-in-progress-v<from>-to-v<to>` и проходит `PRAGMA quick_check` с `user_version == from`, он сохраняется без перезаписи;
   * иначе через SQLite backup API создаётся `app.db.pre-migration-v<from>.tmp`, проверяется через `quick_check` и `user_version == from` и атомарно переименовывается в `app.db.pre-migration-v<from>`;
   * перед передачей управления `onUpgrade` записывается маркер незавершённой миграции; при сбое копирования `.tmp` удаляется, миграция не запускается, показывается фатальный экран.
4. **Открытие Drift и миграция:** открывается `AppDatabase` с `PRAGMA foreign_keys = ON` и `PRAGMA busy_timeout = 5000`, выполняется транзакционная `onUpgrade` и контрольный `SELECT 1`. При успехе `markMigrationSucceeded` архивирует backup с UTC-меткой времени и удаляет маркер; при откате миграции показывается фатальный экран, `app.db` не сбрасывается.
5. **Тестируемость миграций:** `DatabaseBootstrap` принимает целевую `schemaVersion`, часы и обработчик миграции через инъекцию, чтобы файловые тесты и `SchemaVerifier` (по `drift_schemas/`) могли проверять все выпущенные версии.

Политика безопасности данных, bootstrap-жизненный цикл и модель угроз для десктопной поставки зафиксированы в `openspec/platforms/linux_flutter.md` и `openspec/project.md`.

---

## 5. Desktop UX и DnD-архитектура

Продуктовые требования к диалогам, пустым состояниям, превью описаний (2 строки с ellipsis) и текстам ошибок находятся в `openspec/specs/kanban/*.md`. Архитектурные требования к UI на Linux Desktop:

* **Последовательность DnD:** `BoardsBloc` (для `reorderBoards`) и `BoardDetailBloc` (для `reorderLists` и `moveCard`) обрабатывают события перестановки с трансформером `sequential()` из `bloc_concurrency`; `CardChecklistCubit` сериализует операции с чек-листом (включая `reorderItem` за ручку `Icons.drag_indicator`) через `isMutating` и выполняет откат при `databaseFailure`.
* **Прокрутка, ширина диалогов и мышь:** явный вертикальный `Scrollbar` для сетки досок на `/boards`, горизонтальный `Scrollbar` для ряда колонок и вертикальные `Scrollbar` внутри колонок и в `CardFormDialogScaffold`, настроенные без конфликта с `Draggable` / `DragTarget` (левая кнопка мыши без long-press, включая вертикальную автопрокрутку у краёв при перетаскивании пунктов длинного чек-листа). Диалоги карточки (`CreateCardDialog`, `EditCardDialog`, `CardPreviewDialog`) используют общий ограничитель ширины `cardDialogMaxWidth` (`<= 50%` ширины экрана приложения при ширине `>= 640 px`) и автоперенос слов во всех полях и пунктах чек-листа, а ошибка валидации/сохранения самой карточки закреплена над кнопками действий.
* **Клавиатура в диалогах:** в состоянии покоя или после ошибки `Escape` закрывает диалог без сохранения; во время отправки (`DialogActionCubit`) закрытие через `Escape` и «Отмена» блокируется (`PopScope`), пока операция не завершится; `Enter` отправляет однострочные диалоги и не отправляет преждевременно многострочное поле описания карточки.
* **Блокировка повторной отправки:** все формы Auth и диалоги Kanban отключают кнопку подтверждения и игнорируют повторные клики/Enter на время асинхронной операции.

---

## 6. Style Guide

`analysis_options.yaml`:

```yaml
include: package:very_good_analysis/analysis_options.yaml

analyzer:
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"
    - "build/**"
    - "linux/**"
    - "test/core/database/generated_migrations/**"
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true

linter:
  rules:
    public_member_api_docs: false
    prefer_const_constructors: true
    prefer_final_locals: true
    avoid_print: true
    always_use_package_imports: true
```

* Файлы: `snake_case.dart`.
* Импорты: `package:desks/...`.
* Сущности, типизированные ошибки и состояния/события BLoC — через `freezed`; Value Objects — иммутабельные наследники `ValueObject<T>`.
* На Flutter `>=3.50` виджетные файлы пока сохраняют `package:flutter/material.dart` (миграция на `package:material_ui/material_ui.dart` вынесена отдельно), поэтому `dart analyze` выводит только `info`-предупреждения об этом импорте при 0 ошибок и 0 warning'ов.
* Форматирование: `dart format --line-length 80`.

---

## 7. Стратегия TDD

Каждая задача идёт циклом Red → Green → Refactor. Падающий тест выводится из сценария OpenSpec. Каждый сценарий OpenSpec получает хотя бы один тест на наиболее подходящем уровне; отчёт покрытия используется для поиска пропущенных ветвей.

* **Domain.** Валидация value objects (`String.length`, `Position > 0`), расчёт позиции, перенумерация (без переносимого элемента) и граничные зазоры (`< 0.001`, включая вставку в начало при `first < 0.002`).
* **Application.** Методы `AuthService`, `BoardsService`, `BoardDetailService` с `mocktail`, включая отказы репозиториев и проверку владения (`boardNotFound` / `listNotFound` / `cardNotFound`).
* **Infrastructure.** Drift на `NativeDatabase.memory()`: уникальность email `COLLATE NOCASE`, каскадное удаление, транзакции `reorderLists` и `moveCard` с перенумерацией по `targetIndex`. Файловые тесты `DatabaseBootstrap`: `PRAGMA quick_check` на повреждённом файле, миграции со всех выпущенных версий, защита существующего `pre-migration-v<N>` и неизменность `app.db` при сбое backup или миграции. `PasswordHasher` в `Isolate.run`. Фейк secure storage с ошибками чтения, записи и удаления.
* **Presentation.** `bloc_test` для `AuthBloc` (включая `registrationSessionFailure`, `isLoggingOut`, повторный сбой выхода, ошибки старта `getCurrentUser`), форм, `BoardsBloc` и `BoardDetailBloc` (`sequential()`). Widget-тесты на пустые состояния, диалоги, блокировку повторной отправки, превью описания (2 строки), русские тексты ошибок, отмену и no-op перетаскивания, редиректы (включая `/register` -> `/login` и неизвестные маршруты).
* **Сквозной тест (`integration_test`).** Регистрация → доска → колонка → карточка → перезапуск с сохранённым `current_user_id` → данные на месте. Выход и повторный вход. Частичный успех регистрации (SQLite ok, Keyring error) → переход на `/login` с пояснением → успешный вход теми же данными.

---

## 8. Порядок реализации

Спецификации MVP готовы в `openspec/specs/`. Дальше код.

### Этап 0. Каркас

1. `flutter create --org ru.itwk --platforms=linux --project-name desks .` (из корня репозитория, рядом с `openspec/`).
2. Проверить в `linux/CMakeLists.txt`: `APPLICATION_ID` остаётся валидным rDNS `ru.itwk.desks` для `Release` (`ru.itwk.desks.dev` для `Debug`/`Profile`), `BINARY_NAME` — `desks`; `getApplicationSupportDirectory()` на Ubuntu возвращает `~/.local/share/ru.itwk.desks` в Release (и `~/.local/share/ru.itwk.desks.dev` в Debug/Profile).
3. Зависимости: `flutter_localizations` (SDK), `drift`, `path_provider`, `path`, `flutter_bloc`, `bloc_concurrency`, `fpdart`, `freezed_annotation`, `get_it`, `flutter_secure_storage`, `cryptography`, `go_router`, `uuid`.
4. Dev-зависимости: `build_runner`, `drift_dev`, `freezed`, `very_good_analysis`, `mocktail`, `bloc_test`, `integration_test`.
5. `analysis_options.yaml` и проверка, что Linux-сборка видит `libsecret`.

### Этап 1. Core

1. `UniqueId` (UUID v4) и `ValueObject`.
2. `DatabaseBootstrap` (`PRAGMA quick_check`, чтение `user_version`, атомарный SQLite backup без перезаписи существующей копии) и `AppDatabase` с внешними ключами и фатальным экраном ошибки открытия.
3. Каркас `AuthBloc` в состоянии `unknown`, `GoRouter` с редиректом на `/splash` и fallback неизвестных маршрутов, `MaterialApp.router` с `Locale('ru')` и `flutter_localizations`.

### Этап 2. Auth

1. Domain: `EmailAddress`, `Password`, `User`, `AuthFailure` (включая `registrationSessionFailure`), `IAuthRepository`.
2. Infrastructure: `PasswordHasher` (`Isolate.run`), таблица `users`, `SqliteAuthRepository`, ключ `current_user_id`.
3. Application: `AuthService` (регистрация, вход, восстановление сессии со всеми сбоями старта, выход).
4. Presentation: `/login`, `/register` (с loading-состоянием и явным переходом на `/login` при `registrationSessionFailure`), связка со `/splash` и `/boards` (с `isLoggingOut` на кнопке «Выйти»).

### Этап 3. Kanban

1. Domain: value objects, сущности, `BoardDetail` / `BoardListWithCards`, `KanbanFailure`, `IKanbanRepository` с `targetIndex`.
2. Первый вертикальный срез: создание и отображение доски → колонки → карточки → перезапуск с сохранёнными данными. Только после него добавляются редактирование, удаление и перестановки.
3. Infrastructure: таблицы, DAO, транзакции `reorderLists` и `moveCard` (по `targetIndex`), единая проверка владения.
4. Application: `BoardsService` и `BoardDetailService`.
5. До окончательной отделки доски — технологический прототип `Draggable` / `DragTarget`: индикатор вставки, пустая колонка, автопрокрутка, горизонтальный и вертикальный `Scrollbar`, отмена и no-op. Затем presentation для `/boards` и `/boards/:boardId` (включая переименование и удаление открытой доски из `AppBar`).

### Этап 4. Проверка

1. `dart analyze` — без замечаний.
2. `flutter test --coverage` — все сценарии спецификаций покрыты тестами; отчёт покрытия используется для поиска пропущенных ветвей.
3. Сквозные `integration_test` на Linux, включая сбой записи сессии после регистрации.
4. Ручная проверка на Ubuntu: Keyring доступен, файл базы лежит в `~/.local/share/ru.itwk.desks/app.db`, системные контекстные меню на русском, перетаскивание мышью с автопрокруткой сохраняется после перезапуска, сбой backup не меняет исходную базу.
