# Перетаскивание досок, перенос карточек между досками и копирование карточек (`v1.4.0`)

Это предложение расширяет продуктовые и технические контракты канбана (`openspec/project.md`, `openspec/specs/kanban/{boards,cards,ordering}.md`, `openspec/specs/use_cases.md`, `openspec/specs/data_model.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`), добавляя пользовательский порядок досок на `/boards`, перенос карточек между досками и копирование карточек через меню карточки `⋮`.

## Мотивация

1. **Свободный порядок досок на `/boards`:** ранее доски сортировались строго по `created_at DESC, id ASC` без возможности ручной перестановки. Пользователь должен свободно перетаскивать плитки досок мышью (без long-press) на любое место сетки с сохранением порядка в БД.
2. **Перенос карточек между досками:** ранее перенос карточки ограничивался колонками открытой доски. Пользователь должен уметь перенести карточку на любую другую свою доску (и в любую её колонку) через пункт «Переместить» в меню карточки `⋮`.
3. **Копирование карточек:** пользователь должен уметь создать копию карточки в ту же колонку, в другую колонку или на другую доску через пункт «Копировать» в меню карточки `⋮` с полным сохранением названия, описания и цвета.

## Изменения контракта

1. **Схема базы данных `v3 → v4` (`openspec/specs/data_model.md`):**
   * В таблицу `boards` добавлена колонка `position` (`REAL NOT NULL` в SQLite, `DOUBLE PRECISION NOT NULL CHECK (position > 0)` в эталонном SQL).
   * Индекс `idx_boards_owner_created` удалён и заменён на покрывающий индекс `idx_boards_owner_pos ON boards (owner_id, position, id)`.
   * Каноническая сортировка досок: `WHERE owner_id = :ownerId ORDER BY position ASC, id ASC`.
   * Транзакционная миграция `v3 → v4` (а также сквозные `v1 → v4` и `v2 → v4`) проставляет для каждого `owner_id` существующим доскам позиции `1024.0, 2048.0, 3072.0, ...` в их текущем порядке `created_at DESC, id ASC`, сохраняя визуальный порядок досок пользователя после обновления.
   * Версия схемы поднята до `AppDatabase.latestSchemaVersion = 4`, снят `drift_schemas/drift_schema_v4.json`, добавлен `SchemaVerifier` для `v1/v2/v3 → v4`.
   * Валидатор резервных копий `SqliteBackupRestorer._validateDesksSchema` проверяет наличие `boards.position` при `schemaVersion >= 4` и автоматически мигрирует копии `v1`, `v2` и `v3` до `v4` на временном файле.

2. **Порядок и перетаскивание досок (`openspec/specs/kanban/boards.md`, `ordering.md`):**
   * `PositionCalculator` теперь обслуживает три контейнера: доски одного пользователя (`owner_id`), колонки одной доски (`board_id`) и карточки одной колонки (`list_id`).
   * Новая доска (`createBoard`) вставляется в **начало** списка (`targetIndex = 0` через `PositionCalculator.prependPosition`, с перенумерацией при зазоре `< 0.001`), оставаясь в левом верхнем углу сетки `/boards` до ручного перемещения пользователем.
   * Переименование доски (`renameBoard`) и смена цвета (`updateBoardColor`) сохраняют `position`; удаление (`deleteBoard`) не пересчитывает позиции остальных досок.
   * Новая операция `reorderBoards(ownerId, boardId, targetIndex) -> Unit | KanbanFailure`:
     * выполняется в одной ACID-транзакции хранилища по `targetIndex` (индексу в списке без самой доски; UI не передаёт предвычисленный `position`);
     * чужая или отсутствующая доска → `KanbanFailure.boardNotFound`;
     * возврат на прежнее место (`targetIndex == sourceIndex`) → строго no-op без записи в БД;
     * в `BoardsBloc` перестановки обрабатываются последовательно (`sequential()` из `bloc_concurrency`) с оптимистичным отображением, согласованием с потоком `watchBoards`, откатом и текстом «Не удалось сохранить изменения» при ошибке.
   * В UI `/boards`: перетаскивание плитки левой кнопкой мыши (без long-press), визуальный индикатор места вставки, вертикальная автопрокрутка при переполнении сетки, отмена/отпускание вне цели → no-op, отсутствие конфликта с кликом по плитке и кнопкой меню `⋮` («Действия с доской»).

3. **Меню карточки `⋮` и диалоги переноса/копирования (`openspec/specs/kanban/cards.md`, `use_cases.md`):**
   * Существующая кнопка меню `⋮` («Действия с карточкой») расширяется до 5 пунктов в порядке: **«Редактировать»**, **«Изменить цвет»**, **«Переместить»**, **«Копировать»**, **«Удалить»**.
   * Новые операции в `IKanbanRepository` и `BoardDetailService`:
     * `listBoardsWithLists(ownerId) -> List<BoardWithLists> | KanbanFailure` (все доски пользователя и их колонки в актуальном порядке `position ASC, id ASC`);
     * `moveCardToBoard(ownerId, sourceBoardId, cardId, targetBoardId, targetListId) -> Unit | KanbanFailure` — в одной ACID-транзакции проверяет владение (`sourceBoardId`/`targetBoardId` → `boardNotFound`, `targetListId` на `targetBoardId` → `listNotFound`, `cardId` на `sourceBoardId` → `cardNotFound`). При `card.listId == targetListId` — строго no-op. Иначе переносит карточку в конец `targetListId` (`PositionCalculator.appendPosition`), сохраняя `id`, `title`, `description`, `color_hex`, `created_at`; позиции исходной колонки не пересчитываются;
     * `copyCard(ownerId, sourceBoardId, cardId, targetBoardId, targetListId) -> KanbanCard | KanbanFailure` — в одной ACID-транзакции с той же матрицей владения создаёт новую карточку с новым UUID v4 `id` и новым `created_at`, с идентичными `title`, `description`, `color_hex` в конце `targetListId` (`PositionCalculator.appendPosition`); исходная карточка не изменяется.
   * Модальные диалоги (`CardTransferDialog` для режимов `move` / `copy`):
     * «Переместить карточку» (кнопки «Отмена» и «Переместить») и «Копировать карточку» (кнопки «Отмена» и «Копировать»);
     * выбор **«Доска»** и **«Колонка»**, по умолчанию выбраны текущая доска и текущая колонка;
     * при отсутствии колонок на выбранной доске отображается подсказка **«На выбранной доске нет колонок»**, кнопка подтверждения заблокирована;
     * в «Переместить карточку» при выборе текущей доски и текущей колонки кнопка «Переместить» неактивна;
     * в «Копировать карточку» при выборе текущей доски и текущей колонки кнопка «Копировать» сразу активна;
     * соблюдены единые правила диалогов (`DialogActionCubit`, `PopScope(canPop: !state.isSubmitting)`, блокировка и индикатор прогресса при отправке, закрытие по `Escape` в состоянии покоя, маппинг ошибок 1-в-1).

4. **Версия:** `1.4.0+8`.

## Влияние на файлы и документацию

* `openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/kanban/{boards,cards,ordering}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.4.0+8`), `lib/core/config/app_info.dart` (`1.4.0`).
* `lib/core/database/{tables.dart,app_database.dart}`, `drift_schemas/drift_schema_v4.json`, `test/core/database/generated_migrations/`.
* `lib/features/settings/infrastructure/sqlite_backup_restorer.dart`.
* `lib/features/kanban/{domain,application,infrastructure,presentation}/`.
* `test/`, `integration_test/app_test.dart`, `tool/capture_screenshots_test.dart`, `tool/generate_diagrams.py`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `linux/packaging/deb.md`, `docs/README.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
