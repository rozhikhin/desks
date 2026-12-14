# Чек-листы при создании карточки, перетаскивание пунктов, компактный шаг и макет диалогов карточки (`v1.7.0`)

Это предложение расширяет продуктовые и технические контракты Desks (`openspec/specs/{use_cases}.md`, `openspec/specs/kanban/{cards,boards,ordering}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`), улучшая UX работы с карточками и чек-листами без изменения схемы базы данных (`schemaVersion = 6`).

## Мотивация

1. **Чек-лист сразу при создании карточки:** пользователю неудобно сначала создавать пустую карточку, закрывать диалог и переоткрывать её ради добавления подзадач.
2. **Порядок подзадач перетаскиванием:** таблица `card_checklist_items` уже хранит `position` и индекс `idx_checklist_items_card_pos(card_id, position, id)`, однако в интерфейсе не было возможности менять порядок пунктов.
3. **Компактность и читаемость длинных текстов:** стандартные отступы Material `Checkbox` и `IconButton` делали строки чек-листа излишне высокими, диалог редактирования имел фиксированную ширину `560 px`, а однострочные поля прокручивались горизонтально вместо переноса слов.

## Изменения контракта

1. **Версия и схема БД:**
   * Версия приложения поднята до **`1.7.0+11`** (`AppInfo.version = '1.7.0'`).
   * Схема БД **`schemaVersion = 6` остаётся неизменной** (миграция не требуется, `card_checklist_items` и `idx_checklist_items_card_pos` уже созданы в `v6`).

2. **Создание карточки с чек-листом (`openspec/specs/use_cases.md`, `cards.md`):**
   * Операция `createCard` принимает опциональный список черновых пунктов `checklistItems: List<{title: string, isCompleted: bool}> = []`.
   * Порядок валидации до обращения к хранилищу: `title` (`emptyTitle` / `titleTooLong`) → `description` (`descriptionTooLong`) → каждый элемент `checklistItems` по порядку (`emptyChecklistItemTitle` / `checklistItemTitleTooLong`, без вызова хранилища).
   * В той же ACID-транзакции после вставки карточки все пункты сохраняются в `card_checklist_items` с позициями `1024.0, 2048.0, 3072.0, ...` (`1024.0 * (index + 1)`), новыми UUID v4 `id` и выбранными статусами `is_completed`.
   * В диалоге «Новая карточка» (`CreateCardDialog`, переведён на `Dialog` единообразно с `EditCardDialog`) сразу отображается переиспользуемая секция «Чек-лист» (`CardChecklistSection` с `CardChecklistCubit.draft()`): добавление, переключение чекбоксов (`TextDecoration.lineThrough`), inline-редактирование, удаление, перестановка перетаскиванием, живой счётчик и полоса прогресса. Активное inline-редактирование пункта автоматически сохраняется при нажатии «Создать»; не отправленный кнопкой/клавишей `Enter` текст в поле «Добавить пункт...» не добавляется автоматически. При «Отмена» или `Escape` (вне активного inline-редактирования) в БД ничего не записывается.

3. **Перестановка пунктов чек-листа перетаскиванием (`openspec/specs/use_cases.md`, `ordering.md`, `cards.md`, `boards.md`):**
   * Добавлена операция `reorderChecklistItems(ownerId, boardId, cardId, itemId, targetIndex) -> Unit | KanbanFailure`:
     * Проверка владения `ownerId → boardId → cardId → itemId` (`boardNotFound`, `cardNotFound`, `checklistItemNotFound`) в одной ACID-транзакции.
     * `targetIndex` — индекс в списке пунктов карточки без переносимого пункта (`0..neighbors.length`).
     * При `targetIndex == sourceIndex` — строгий no-op без записи и перенумерации.
     * Расчёт новой позиции через `PositionCalculator` (с перенумерацией соседей при зазоре `< 0.001` или некорректном кандидате).
   * В UI перетаскивание выполняется основным нажатием мыши (без long-press) за явную ручку `Icons.drag_indicator` слева от чекбокса с визуальным индикатором места вставки.
   * На время активного inline-редактирования, записи в БД (`isBusy`) или при `< 2` пунктов перетаскивание отключается. Операции выполняются последовательно (`isMutating`-блокировка), при ошибке (`databaseFailure`) порядок в UI откатывается к предыдущему и выводится сообщение об ошибке.
   * Успешная перестановка реактивно обновляет как открытый диалог, так и `/boards/today` (при перезапуске порядок сохраняется).
   * На виртуальной доске «Сегодня» (`CardPreviewDialog`) чек-лист остаётся строго read-only (без ручек DnD, чекбоксов и редактирования).

4. **Компактное расстояние между пунктами чек-листа (`cards.md`, `boards.md`):**
   * Уменьшены вертикальные отступы и высота элементов управления (`Checkbox` с `VisualDensity(horizontal: -4, vertical: -4)` и `MaterialTapTargetSize.shrinkWrap`, кнопки действий `26×26 px` с иконками `16 px`, ручка DnD `22×26 px`, шаг между строками `2 px`; в `CardPreviewDialog` — вертикальный отступ `1.5 px` на строку и иконки `16 px`) без обрезания текста, наложений и потери удобства клика мышью.

5. **Ширина диалогов карточки ≤ 50% экрана и автоперенос слов (`cards.md`, `boards.md`, `linux_flutter.md`):**
   * Максимальная ширина диалогов `EditCardDialog`, `CreateCardDialog` и `CardPreviewDialog` ограничена половиной ширины экрана приложения (`screenWidth * 0.5` для `screenWidth >= 640`, с безопасным минимумом `min(screenWidth - 32, max(halfWidth, 320.0))` для экстремально узких окон `< 640 px`).
   * Во всех текстовых элементах и полях ввода карточки («Название» с `maxLines: 3` без вставки `\n` по `Enter`, «Описание», пункты чек-листа при просмотре, добавлении и inline-редактировании, заголовок и пункты в `CardPreviewDialog`) включён автоперенос слов (`softWrap`) без горизонтального переполнения и скрытого `maxLength`.

## Влияние на файлы и документацию

* `openspec/specs/{use_cases}.md`, `openspec/specs/kanban/{cards,boards,ordering}.md`, `openspec/platforms/{linux_flutter,web_symfony}.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.7.0+11`), `lib/core/config/app_info.dart` (`1.7.0`).
* `lib/features/kanban/{domain,application,infrastructure,presentation}/`.
* `test/`, `integration_test/app_test.dart`, `tool/capture_screenshots_test.dart`, `tool/generate_diagrams.py`, `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `linux/packaging/deb.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`.
