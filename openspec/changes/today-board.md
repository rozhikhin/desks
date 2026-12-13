# Виртуальная доска «Сегодня» и настройка рабочего пространства (`v1.5.0`)

Это предложение расширяет продуктовые и технические контракты Desks (`openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/settings/spec.md`, `openspec/specs/kanban/{boards,lists,cards}.md`, `openspec/specs/auth/spec.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`), добавляя системную виртуальную доску **«Сегодня»** — реактивную проекцию всех карточек текущего пользователя в статусе «В работе» — и независимую настройку **«Формировать список Сегодня»** на экране `/settings`.

## Мотивация

1. **Единый срез текущих задач:** при работе с несколькими досками пользователю нужен общий экран задач «В работе» со всех его досок без ручного копирования и дублирования карточек.
2. **Безопасная и управляемая проекция:** доска «Сегодня» включается по желанию пользователя в настройках, всегда доступна первой на `/boards` и работает строго как реактивная проекция поверх реальных таблиц без риска случайного удаления или рассинхронизации.

## Изменения контракта

1. **Схема базы данных `v4 → v5` (`openspec/specs/data_model.md`):**
   * Добавляется таблица персональных настроек рабочего пространства `user_settings`:
     * `user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE`
     * `show_today_board INTEGER NOT NULL DEFAULT 0 CHECK (show_today_board IN (0, 1))`
   * Отсутствие строки для `user_id` трактуется как значение по умолчанию `showTodayBoard = false`.
   * Транзакционная миграция `v4 → v5` (а также сквозные `v1..v4 → v5`) создаёт `user_settings`, не затрагивая существующие таблицы `users`, `boards`, `board_lists`, `cards` и `backup_settings`.
   * Версия схемы поднята до `AppDatabase.latestSchemaVersion = 5`, снят эталон `drift_schemas/drift_schema_v5.json`, добавлен `SchemaVerifier` для `v5` и миграций `v1/v2/v3/v4 → v5`.
   * Валидатор резервных копий `SqliteBackupRestorer._validateDesksSchema` проверяет наличие `user_settings` при `schemaVersion >= 5` и автоматически мигрирует копии `v1`, `v2`, `v3` и `v4` до `v5` на временном файле.

2. **Настройка «Формировать список Сегодня» (`openspec/specs/settings/spec.md`, `use_cases.md`):**
   * На экране `/settings` над разделом «Резервное копирование» добавляется независимая карточка **«Рабочее пространство»** с переключателем (`SwitchListTile`) **«Формировать список Сегодня»** (по умолчанию выключен).
   * Переключатель работает независимо от состояния чекбокса «Выполнять резервное копирование» и не влияет на флаг несохранённых правок формы бэкапа.
   * Переключение сохраняется **мгновенно** (auto-save) в `user_settings` для текущего `user_id` через `UserPreferencesService.setShowTodayBoard(userId, enabled)` и переживает перезапуск приложения.
   * При сбое БД переключатель откатывается к прежнему состоянию и выводится `SettingsFailure.databaseFailure` («Не удалось сохранить или прочитать настройки»).

3. **Плитка «Сегодня» на `/boards` (`openspec/specs/kanban/boards.md`):**
   * При `showTodayBoard == true` в левом верхнем углу сетки `/boards` (всегда первой, до всех пользовательских досок) отображается системная плитка **«Сегодня»**.
   * Цвет плитки и шапки экрана «Сегодня» всегда красный (`#B04632`, `BoardColor.redHex`).
   * На плитке «Сегодня» в правом верхнем углу отображается неинтерактивная системная иконка `Icons.today_outlined`; кнопка меню `⋮` («Действия с доской») отсутствует.
   * Плитка «Сегодня» не является `Draggable`, не содержит `DragTarget` и не принимает перенос пользовательских досок перед собой; перетаскивание пользовательских досок работает без сдвига индексов (`0..boards.length - 1`).
   * При 0 пользовательских досок и `showTodayBoard == true` в `AppBar` видна кнопка `+` («Создать доску»), в сетке отображается плитка «Сегодня», а ниже — блок пустого состояния («У вас пока нет досок» и кнопка «Создайте первую доску»).
   * Виртуальная доска «Сегодня» **никогда** не включается в `listBoards` и `listBoardsWithLists`, поэтому не попадает в выпадающий список целевых досок в диалогах «Переместить карточку» и «Копировать карточку».

4. **Экран доски «Сегодня» (`/boards/today`, `openspec/specs/kanban/boards.md`, `lists.md`, `cards.md`, `auth/spec.md`):**
   * Защищённый маршрут `/boards/today` регистрируется в роутере строго перед `/boards/:boardId`. При прямом переходе на `/boards/today` (или возврате «Назад» из `/settings`) при выключенной настройке (после получения актуального значения из БД) приложение перенаправляет на `/boards`.
   * `TodayBoardService.watchTodayBoard(ownerId)` формирует реактивную проекцию поверх `boards`, `board_lists`, `cards` строго для текущего `ownerId` (защита от IDOR):
     * колонка исходной доски считается статусом «В работе», если `title.trim().toLowerCase() == 'в работе'` (сопоставление выполняется в коде приложения для корректной регистронезависимой обработки кириллицы);
     * колонки на «Сегодня» соответствуют реальным доскам пользователя в порядке `boards.position ASC, id ASC`; заголовок колонки — название исходной доски, оформление — цвет исходной доски (верхняя акцентная полоса и тонированный фон);
     * если на одной доске несколько колонок с названием «В работе», их карточки объединяются в одну колонку доски в порядке `board_lists.position ASC, board_lists.id ASC`, а внутри каждой колонки — `cards.position ASC, cards.id ASC`;
     * доски без колонки «В работе» или с 0 карточек в ней не отображаются;
     * если ни на одной доске нет карточек «В работе», отображается пустое состояние («На сегодня нет задач в работе», пояснение и кнопка «К доскам»).
   * Любое изменение карточек, колонок «В работе» или досок на других экранах автоматически обновляет «Сегодня».
   * Ограничения интерфейса на `/boards/today`:
     * красная шапка `#B04632` без кнопки меню доски `⋮` (доступны только кнопка возврата «К доскам» и главное меню `AppMenuButton`);
     * нет кнопок «Добавить колонку» и «Добавить карточку»;
     * нет меню колонки и меню карточки `⋮` («Действия с карточкой»);
     * нет перетаскивания (DnD) колонок и карточек.
   * Карточки отображаются на всю внутреннюю ширину колонки с сохранением их цвета (`color_hex`) и превью описания до 2 строк; клик по карточке открывает read-only диалог просмотра (`CardPreviewDialog`: заголовок, исходная доска, полное описание, кнопки «Перейти к доске» и «Закрыть»), клик по заголовку колонки переходит на `/boards/:sourceBoardId`.

5. **Версия:** `1.5.0+9`.

## Влияние на файлы и документацию

* `openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/auth/spec.md`, `openspec/specs/settings/spec.md`, `openspec/specs/kanban/{boards,lists,cards}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.5.0+9`), `lib/core/config/app_info.dart` (`1.5.0`).
* `lib/core/database/{tables.dart,app_database.dart}`, `drift_schemas/drift_schema_v5.json`, `test/core/database/generated_migrations/`.
* `lib/features/settings/{domain,application,infrastructure,presentation}/` (включая `sqlite_backup_restorer.dart`).
* `lib/features/kanban/{domain,application,infrastructure,presentation}/`.
* `lib/core/{di/injection.dart,router/app_router.dart}`, `lib/app.dart`.
* `test/`, `integration_test/app_test.dart`, `tool/capture_screenshots_test.dart`, `tool/generate_diagrams.py`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
