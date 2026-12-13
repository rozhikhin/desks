# Компоновка карточек, меню и цвета досок, колонок и карточек (`v1.3.0`)

Это предложение расширяет продуктовые и технические контракты канбана (`openspec/specs/kanban/*.md`, `openspec/specs/use_cases.md`, `openspec/specs/data_model.md`) для улучшения эргономики доски и добавления цветовой маркировки всех сущностей канбана.

## Мотивация

1. **Карточки на всю ширину колонки:** ранее ширина плитки карточки в колонке зависела от длины её заголовка и описания. Карточки должны изначально занимать всю внутреннюю ширину колонки независимо от объёма текста.
2. **Компактное вертикальное размещение карточек:** ранее из-за крупных слотов вставки и нижних отступов карточки находились слишком далеко друг от друга. Карточки должны располагаться вплотную друг под другом с минимальным вертикальным отступом и прижиматься к верхней части колонки.
3. **Меню и цвета карточек:** у каждой карточки должно быть собственное меню действий (редактирование, изменение цвета, удаление) и возможность задавать/сбрасывать цвет из палитры.
4. **Меню и цвета колонок:** существующее меню колонки расширяется возможностью назначать и сбрасывать цвет колонки из палитры.
5. **Меню доски и изменение цвета после создания:** ранее цвет доски можно было выбрать только при создании. Меню действий с доской (на плитке `/boards` и в шапке `/boards/:boardId`) должно позволять изменять цвет доски после её создания.

## Изменения контракта

1. **Схема базы данных `v2 → v3` (`openspec/specs/data_model.md`):**
   * В `board_lists` добавлена колонка `color_hex` (`TEXT NULL` в SQLite, `CHAR(7) NULL` в эталонном SQL).
   * В `cards` добавлена колонка `color_hex` (`TEXT NULL` в SQLite, `CHAR(7) NULL` в эталонном SQL).
   * Версия схемы поднята до `AppDatabase.latestSchemaVersion = 3` с транзакционной миграцией `v2 → v3` (и поддержкой сквозной миграции `v1 → v3`).
   * Валидатор резервных копий `SqliteBackupRestorer._validateDesksSchema` проверяет наличие `color_hex` на `board_lists` и `cards` при `schemaVersion >= 3` и автоматически мигрирует копии `v1` и `v2` до `v3` на временном файле.
2. **Палитра цветов (`BoardColor.palette`):**
   * Используется единая фиксированная палитра из 8 цветов верхнего регистра (`#0079BF`, `#D29034`, `#519839`, `#B04632`, `#89609E`, `#CD5A91`, `#4BBF6B`, `#00AECC`).
   * Для **досок** цвет обязателен (изменяется после создания; сброс в `null` не предусмотрен).
   * Для **колонок** и **карточек** цвет опционален (`null` означает «Без цвета» — оформление по умолчанию).
   * Любое не-`null` значение вне палитры (включая нижний регистр, отсутствие `#` или пустую строку) приводит к `KanbanFailure.invalidColor`.
3. **Новые операции (`openspec/specs/use_cases.md`, `IKanbanRepository`, `BoardsService`, `BoardDetailService`):**
   * `updateBoardColor(ownerId, boardId, colorHex) -> Unit | KanbanFailure`
   * `updateListColor(ownerId, boardId, listId, colorHex?) -> Unit | KanbanFailure`
   * `updateCardColor(ownerId, boardId, cardId, colorHex?) -> Unit | KanbanFailure`
   * Единая матрица владения: чужая/отсутствующая доска → `boardNotFound`; колонка другой доски/отсутствующая → `listNotFound`; карточка другой доски/отсутствующая → `cardNotFound`.
   * Переименование колонки (`renameList`), редактирование карточки (`updateCard`) и перестановка/перенос (`reorderLists`, `moveCard`) сохраняют назначенный `color_hex`.
4. **Унифицированные меню и диалог выбора цвета (`ColorPickerDialog`):**
   * **Меню доски** (`Действия с доской` — на плитке `/boards` и в шапке `/boards/:boardId`): **«Переименовать»**, **«Изменить цвет»**, **«Удалить»**.
   * **Меню колонки** (`Действия с колонкой`): **«Переименовать»**, **«Изменить цвет»**, **«Удалить»**.
   * **Меню карточки** (`Действия с карточкой`): **«Редактировать»**, **«Изменить цвет»**, **«Удалить»**. Открытие меню карточки не открывает диалог редактирования.
   * **Диалог выбора цвета (`ColorPickerDialog`):**
     * «Цвет доски» (8 цветов, без «Без цвета»);
     * «Цвет колонки» («Без цвета» + 8 цветов);
     * «Цвет карточки» («Без цвета» + 8 цветов).
     * Кнопки: «Отмена» и «Сохранить»; блокировка во время отправки (`PopScope`, индикатор прогресса); `Escape` закрывает в состоянии покоя.
5. **Компоновка карточек и DnD (`openspec/specs/kanban/cards.md`, `BoardColumns`):**
   * Карточки растягиваются на всю внутреннюю ширину колонки (`crossAxisAlignment: CrossAxisAlignment.stretch` + `SizedBox(width: double.infinity)`).
   * Минимальный вертикальный отступ между карточками (`6 px`, сверху `4 px`, `Card.margin = EdgeInsets.zero`) и прижатие карточек к верхней части колонки.
   * Во время перетаскивания карточки на соседних карточках дополнительно активируются верхняя/нижняя половины-цели `DragTarget` поверх карточек без изменения размеров и координат макета.
6. **Версия:** `1.3.0+6`.

## Влияние на файлы и документацию

* `openspec/project.md`, `openspec/specs/kanban/{boards,lists,cards}.md`, `openspec/specs/{data_model,use_cases}.md`, `openspec/fixtures/validation_vectors.json`, `openspec/platforms/{linux_flutter,web_symfony}.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.3.0+6`), `lib/core/config/app_info.dart` (`1.3.0`).
* `lib/core/database/{tables.dart,app_database.dart}`, `drift_schemas/drift_schema_v3.json`, `test/core/database/generated_migrations/`.
* `lib/features/settings/infrastructure/sqlite_backup_restorer.dart`.
* `lib/features/kanban/{domain,application,infrastructure,presentation}/`.
* `test/`, `integration_test/app_test.dart`, `tool/capture_screenshots_test.dart`, `tool/generate_diagrams.py`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `linux/packaging/deb.md`, `docs/README.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
