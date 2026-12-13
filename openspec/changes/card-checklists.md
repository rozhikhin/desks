# Вложенные чек-листы подзадач для карточек (`v1.6.0`)

Это предложение расширяет продуктовые и технические контракты Desks (`openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/kanban/{cards,boards,ordering}.md`, `openspec/specs/settings/spec.md`, `openspec/fixtures/validation_vectors.json`, `openspec/platforms/{linux_flutter,web_symfony}.md`), добавляя вложенные чек-листы подзадач внутри карточек с отображением прогресса на плитках и в диалогах.

## Мотивация

1. **Декомпозиция задач:** пользователю нужен лёгкий способ разбивать карточку на конкретные подзадачи с отметкой выполнения без создания лишних карточек.
2. **Наглядный прогресс на доске и на «Сегодня»:** статус выполнения (`выполнено / всего`) должен мгновенно пересчитываться и отображаться как внутри открытой карточки, так и на её плитке (в том числе в read-only проекции `/boards/today`).

## Изменения контракта

1. **Схема базы данных `v5 → v6` (`openspec/specs/data_model.md`):**
   * Добавляется таблица пунктов чек-листа `card_checklist_items`:
     * `id TEXT PRIMARY KEY` (UUID v4)
     * `card_id TEXT NOT NULL REFERENCES cards(id) ON DELETE CASCADE`
     * `title TEXT NOT NULL`
     * `is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1))`
     * `position REAL NOT NULL CHECK (position > 0)`
   * Добавляется покрывающий индекс `idx_checklist_items_card_pos ON card_checklist_items (card_id, position, id)`.
   * Каноническая сортировка пунктов внутри карточки: `ORDER BY position ASC, id ASC`.
   * Транзакционная миграция `v5 → v6` (и сквозные `v1..v5 → v6`) создаёт таблицу `card_checklist_items` и индекс `idx_checklist_items_card_pos`, не затрагивая существующие таблицы.
   * Версия схемы поднята до `AppDatabase.latestSchemaVersion = 6`, снят эталон `drift_schemas/drift_schema_v6.json`, добавлен `SchemaVerifier` для `v6` и миграций `v1..v5 → v6`.
   * Валидатор резервных копий `SqliteBackupRestorer._validateDesksSchema` проверяет наличие `card_checklist_items` при `schemaVersion >= 6` и автоматически мигрирует копии `v1..v5` до `v6` на временном файле.

2. **Валидация и ошибки (`openspec/specs/kanban/cards.md`, `use_cases.md`, `validation_vectors.json`):**
   * Текст пункта чек-листа (`ChecklistItemTitle`): после `trim()` длина от `1` до `200` символов; без `TextField.maxLength` в UI.
   * Добавлена секция `checklist_item_title` в `openspec/fixtures/validation_vectors.json`.
   * Новые варианты `KanbanFailure`:
     * `emptyChecklistItemTitle` → «Текст пункта чек-листа не может быть пустым» (`422`);
     * `checklistItemTitleTooLong` → «Текст пункта чек-листа не может быть длиннее 200 символов» (`422`);
     * `checklistItemNotFound` → «Пункт чек-листа не найден» (`404`).

3. **Контракты операций и перенос/копирование (`openspec/specs/use_cases.md`, `ordering.md`, `cards.md`):**
   * Добавлены 4 операции чек-листа в `IKanbanRepository` и `BoardDetailService` с проверкой владения `ownerId → boardId → cardId → itemId` в одной SQLite-транзакции (защита от IDOR):
     * `addChecklistItem` — добавляет пункт в конец (`PositionCalculator.appendPosition`, перенумерация при зазоре `< 0.001`), `isCompleted = false`;
     * `toggleChecklistItem` — обновляет `is_completed`;
     * `updateChecklistItemTitle` — обновляет `title`;
     * `deleteChecklistItem` — физически удаляет пункт без пересчёта позиций соседей.
   * `watchBoardSnapshot` и `watchTodaySnapshot` включают `card_checklist_items` в `readsFrom` и возвращают пункты для каждой карточки.
   * `moveCard` и `moveCardToBoard` сохраняют `cards.id`, поэтому чек-лист переносится вместе с карточкой.
   * `copyCard` в той же ACID-транзакции клонирует все пункты чек-листа исходной карточки с новыми UUID v4 `id`, сохраняя `title`, `position` и `is_completed`.

4. **Интерфейс и UX (`openspec/specs/kanban/cards.md`, `boards.md`):**
   * **На плитке карточки** (на `/boards/:boardId` и `/boards/today`): при наличии пунктов внизу карточки показывается бейдж прогресса (`Icons.check_box_outlined` + `выполнено/всего`, например `2/5`); при полном выполнении (`5/5`) бейдж выделяется зелёным (`#519839`). При `0` пунктов индикатор не отображается.
   * **В открытой карточке (`EditCardDialog`):** секция «Чек-лист» с прогрессом (`выполнено/всего` + `LinearProgressIndicator`), списком чекбоксов (отмеченные пункты визуально зачёркиваются через `TextDecoration.lineThrough`), inline-редактированием текста (`Enter` сохраняет, `Escape` — в т.ч. после ошибки валидации — отменяет редактирование пункта без закрытия диалога; «Сохранить» карточки при активной правке сначала сохраняет пункт), удалением и добавлением нового пункта (с сохранением фокуса при вводе подряд с клавиатуры; искусственного лимита на число пунктов нет). Все операции с чек-листом сохраняются в SQLite мгновенно (auto-save) и пересчитывают прогресс на лету как внутри диалога, так и на плитке. Во время любой записи блокируются `PopScope`/`Escape`, «Отмена», «Сохранить», «Удалить» и действия чек-листа.
   * **На виртуальной доске «Сегодня» (`/boards/today`):** `CardPreviewDialog` отображает read-only секцию чек-листа с прогрессом и зачёркиванием выполненных пунктов (без возможности менять галочки или редактировать пункты).

5. **Версия:** `1.6.0+10`.

## Влияние на файлы и документацию

* `openspec/project.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/specs/kanban/{cards,boards,ordering}.md`, `openspec/specs/settings/spec.md`, `openspec/fixtures/validation_vectors.json`, `openspec/platforms/{linux_flutter,web_symfony}.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.6.0+10`), `lib/core/config/app_info.dart` (`1.6.0`).
* `lib/core/database/{tables.dart,app_database.dart}`, `drift_schemas/drift_schema_v6.json`, `test/core/database/generated_migrations/`.
* `lib/features/kanban/{domain,application,infrastructure,presentation}/`.
* `lib/features/settings/infrastructure/sqlite_backup_restorer.dart`.
* `test/`, `integration_test/app_test.dart`, `tool/capture_screenshots_test.dart`, `tool/generate_diagrams.py`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
