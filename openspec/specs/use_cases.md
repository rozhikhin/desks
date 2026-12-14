# Контракты операций (Use Cases)

Этот документ задаёт платформенно-независимый слой приложения (**Application Ports / Use Cases**): команды и запросы, порядок валидации, транзакционные границы, правила владения и каталог типизированных ошибок. Поведенческие сценарии (`Given/When/Then`) и дословные русские тексты находятся в [auth/spec.md](auth/spec.md) и `kanban/*.md`.

---

## 1. Аутентификация и сессия (`Auth`)

Операции сессии выполняются последовательно (в рамках клиента или сессии пользователя), чтобы избежать гонок чтения/записи состояния сессии.

### `register(email: string, password: string, confirmPassword: string) -> User | AuthFailure`
* **Валидация (строго в этом порядке, до обращения к хранилищу):**
  1. Проверка `email` (`trim` + `lowercase`, длина `<= 254`, формат `^[^@\s]+@[^@\s]+\.[^@\s]+$`) -> иначе `invalidEmail`.
  2. Проверка `password` (без `trim`, длина `8..128`) -> иначе `invalidPassword`.
  3. Точное равенство `password == confirmPassword` (без `trim`) -> иначе `passwordMismatch`.
* **Действие:**
  1. Создать пользователя (`id`: UUID v4, `email`: нормализованный, `passwordHash`: безопасный односторонний хеш, `createdAt`: текущее время UTC в мс). При конфликте уникальности email (`COLLATE NOCASE` / case-insensitive) -> `emailAlreadyInUse`.
  2. Установить/сохранить сессию нового пользователя.
* **Обработка сбоев после создания строки пользователя:**
  * Если пользователь сохранён, а запись сессии завершилась ошибкой: строка пользователя **не удаляется**, возвращается `registrationSessionFailure` (веб-реализация с единой транзакцией/сессией может объединить шаги или сохранить то же поведение при отказе session backend).

### `login(email: string, password: string) -> User | AuthFailure`
* **Валидация (до обращения к хранилищу):** `email` -> `invalidEmail`, затем `password` -> `invalidPassword`.
* **Действие:**
  1. Найти пользователя по нормализованному email.
  2. Проверить пароль (при отсутствии пользователя выполнить эквивалентную по времени фиктивную проверку, чтобы не различать «email не найден» и «неверный пароль»).
  3. При несовпадении -> `invalidCredentials` (сессия не меняется).
  4. Записать новую сессию -> при ошибке записи `storageFailure`.
* **Результат:** `User`.

### `getCurrentUser() -> User? | AuthFailure`
* **Действие:**
  1. Прочитать идентификатор текущей сессии из хранилища сессии. При ошибке чтения -> `storageReadFailure` (ключ сессии не удалять).
  2. Если сессии нет -> вернуть `null` (состояние `unauthenticated`).
  3. Загрузить пользователя по `id`. При ошибке БД -> `databaseFailure` (ключ сессии не удалять).
  4. Если строка пользователя отсутствует -> попытаться удалить осиротевший ключ сессии (при ошибке удаления вернуть `storageFailure`, но пользователь всё равно не остаётся заблокированным на экране загрузки) и вернуть `null`.
* **Результат:** `User` или `null`.

### `logout() -> Unit | AuthFailure`
* **Действие:** удалить текущую сессию. Строка пользователя и его доски не меняются. При сбое удаления вернуть `storageFailure` и сохранить сессию открытой.

---

## 2. Доски (`Boards`)

Все операции требуют аутентифицированного `ownerId` (UUID v4). Чужие и отсутствующие доски неразличимы (`boardNotFound`).

### `listBoards(ownerId: UUID) -> List<Board> | KanbanFailure` *(на клиенте с подпиской — поток `watchBoards`)*
* **Действие:** вернуть все реальные доски, где `boards.owner_id = ownerId`, отсортированные `position ASC, id ASC`. Виртуальная системная доска «Сегодня» в этот список не входит.

### `listBoardsWithLists(ownerId: UUID) -> List<BoardWithLists> | KanbanFailure`
* **Действие (одна ACID-транзакция чтения):** вернуть все реальные доски, где `boards.owner_id = ownerId` (`ORDER BY position ASC, id ASC`), вместе со списком колонок каждой доски (`ORDER BY position ASC, id ASC`) для диалогов выбора целевой доски и колонки. Виртуальная доска «Сегодня» никогда не включается.

### `watchTodayBoard(ownerId: UUID) -> Stream<TodayBoard | KanbanFailure>` *(в вебе — запрос `getTodayBoard(ownerId)`)*
* **Действие (одна ACID-транзакция чтения на каждое обновление):**
  1. Прочитать все реальные доски `boards.owner_id = ownerId` (`ORDER BY position ASC, id ASC`), колонки этих досок (`ORDER BY position ASC, id ASC`), карточки этих колонок (`ORDER BY position ASC, id ASC`) и пункты чек-листов отобранных карточек (`ORDER BY position ASC, id ASC`).
  2. Отобрать колонки, где `title.trim().toLowerCase() == 'в работе'`.
  3. Для каждой доски пользователя объединить карточки всех её колонок «В работе» (в порядке колонок `position ASC, id ASC`, затем карточек `position ASC, id ASC`), прикрепив к каждой карточке её пункты чек-листа.
  4. Исключить доски, у которых нет колонки «В работе» или суммарно 0 карточек в ней. Вернуть `TodayBoard(columns: [...])`. При ошибке БД -> `databaseFailure`.

### `createBoard(ownerId: UUID, title: string, colorHex: string) -> Board | KanbanFailure`
* **Валидация (порядок проверок до обращения к хранилищу):**
  1. `title` после `trim`: длина `1..100` (`empty` -> `emptyTitle`, `> 100` -> `titleTooLong`).
  2. `colorHex` строго входит в фиксированную палитру из 8 hex-цветов верхнего регистра (`boards.md`) -> иначе `invalidColor`.
* **Действие (одна ACID-транзакция):**
  1. Прочитать текущие доски пользователя (`ORDER BY position ASC, id ASC`).
  2. Вычислить позицию вставки в **начало** (`targetIndex = 0`) по алгоритму [ordering.md](kanban/ordering.md) (`prepend`, с перенумерацией при зазоре `< 0.001`).
  3. Вставить строку `boards` (`id`: UUID v4, `owner_id: ownerId`, нормализованный `title`, `color_hex: colorHex`, `position`, `created_at`: UTC мс).

### `renameBoard(ownerId: UUID, boardId: UUID, title: string) -> Unit | KanbanFailure`
* **Валидация:** `title` -> `emptyTitle` / `titleTooLong`.
* **Действие:** обновить **только** `title` доски, где `id = boardId AND owner_id = ownerId`. `owner_id`, `color_hex`, `position` и `created_at` сохраняются. Если затронуто 0 строк -> `boardNotFound`.

### `updateBoardColor(ownerId: UUID, boardId: UUID, colorHex: string) -> Unit | KanbanFailure`
* **Валидация (до обращения к хранилищу):** `colorHex` строго входит в фиксированную палитру из 8 hex-цветов верхнего регистра (`boards.md`) -> иначе `invalidColor`.
* **Действие:** обновить **только** `color_hex` доски, где `id = boardId AND owner_id = ownerId`. `owner_id`, `title`, `position` и `created_at` сохраняются. Если затронуто 0 строк -> `boardNotFound`.

### `reorderBoards(ownerId: UUID, boardId: UUID, targetIndex: int) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Прочитать все доски, где `boards.owner_id = ownerId` (`ORDER BY position ASC, id ASC`). Если `boardId` отсутствует -> `boardNotFound`.
  2. Если `targetIndex == sourceIndex` -> вернуть `Unit` без записи в БД (no-op).
  3. Исключить `boardId`, проверить `0 <= targetIndex <= neighbors.length`, вычислить новую позицию через `PositionCalculator` (с перенумерацией соседей при зазоре `< 0.001`) и записать обновлённые позиции.

### `deleteBoard(ownerId: UUID, boardId: UUID) -> Unit | KanbanFailure`
* **Действие:** в одной транзакции физически удалить доску (`id = boardId AND owner_id = ownerId`) с каскадным удалением её колонок и карточек. Позиции остальных досок не пересчитываются. Если доска не найдена / чужая -> `boardNotFound`.

---

## 3. Детали доски, колонки и карточки (`BoardDetail`)

Порядок проверки владения для всех операций на доске:
1. Если `boardId` отсутствует или `board.owner_id != ownerId` -> `boardNotFound`.
2. Если указана колонка (`listId` или `targetListId`), и она отсутствует или её `board_id != boardId` -> `listNotFound`.
3. Если указана карточка (`cardId`), и она отсутствует или не лежит ни в одной колонке доски `boardId` -> `cardNotFound`.
4. Если указан пункт чек-листа (`itemId`), и он отсутствует или его `card_id != cardId` -> `checklistItemNotFound`.

### `getBoardDetail(ownerId: UUID, boardId: UUID) -> BoardDetail | KanbanFailure` *(на клиенте с подпиской — поток `watchBoard`)*
* **Действие:** если доска не найдена / чужая -> `boardNotFound`. Иначе вернуть доску, все её колонки (`ORDER BY position ASC, id ASC`), карточки каждой колонки (`ORDER BY position ASC, id ASC`) и пункты чек-листа каждой карточки (`ORDER BY position ASC, id ASC`).

### `createList(ownerId: UUID, boardId: UUID, title: string) -> BoardList | KanbanFailure`
* **Валидация:** `title` -> `emptyTitle` / `titleTooLong`.
* **Действие (одна ACID-транзакция):**
  1. Проверить существование и владение доской `boardId`.
  2. Прочитать текущие позиции колонок доски (`ORDER BY position ASC, id ASC`).
  3. Вычислить позицию вставки в конец по алгоритму [ordering.md](kanban/ordering.md) (`append`), при зазоре `< 0.001` перенумеровать существующие колонки и пересчитать позицию.
  4. Вставить колонку (`id`: UUID v4, `board_id: boardId`, `title`, `position`).

### `renameList(ownerId: UUID, boardId: UUID, listId: UUID, title: string) -> Unit | KanbanFailure`
* **Валидация:** `title` -> `emptyTitle` / `titleTooLong`.
* **Действие:** обновить **только** `title` колонки `listId` на доске `boardId` (при проверке владения доской и колонкой). Позиция и `color_hex` сохраняются.

### `updateListColor(ownerId: UUID, boardId: UUID, listId: UUID, colorHex: string?) -> Unit | KanbanFailure`
* **Валидация (до обращения к хранилищу):** если `colorHex != null`, `colorHex` строго входит в фиксированную палитру из 8 hex-цветов верхнего регистра -> иначе `invalidColor`.
* **Действие:** проверить владение `boardId` (`boardNotFound`) и принадлежность `listId` к `boardId` (`listNotFound`), обновить **только** `color_hex` колонки (`null` сбрасывает цвет). `title` и `position` сохраняются.

### `deleteList(ownerId: UUID, boardId: UUID, listId: UUID) -> Unit | KanbanFailure`
* **Действие:** физически удалить колонку `listId` на доске `boardId` с каскадным удалением её карточек. Позиции соседних колонок не пересчитываются.

### `reorderLists(ownerId: UUID, boardId: UUID, listId: UUID, targetIndex: int) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить доску (`boardNotFound`) и принадлежность `listId` этой доске (`listNotFound`).
  2. Считать актуальный список всех колонок доски (`ORDER BY position ASC, id ASC`), исключить `listId` и проверить `0 <= targetIndex <= neighbors.length` (выход за диапазон считается ошибкой данных/валидации).
  3. Вычислить новую позицию (и при зазоре `< 0.001` — перенумерацию соседей с шагом `1024.0`, затем пересчёт новой позиции).
  4. Записать обновлённые позиции. При любом сбое транзакция целиком откатывается.

### `createCard(ownerId: UUID, boardId: UUID, listId: UUID, title: string, description: string, checklistItems: List<{title: string, isCompleted: bool}> = []) -> KanbanCard | KanbanFailure`
* **Валидация (порядок до обращения к хранилищу):**
  1. `title` -> `emptyTitle` / `titleTooLong` (ошибка заголовка выигрывает у слишком длинного описания и ошибок чек-листа).
  2. `description` после `trim` длиной `0..2000` (внутренние переводы строк сохраняются) -> иначе `descriptionTooLong`.
  3. Каждый элемент `checklistItems` по порядку: `item.title` после `trim` длиной `1..200` -> иначе `emptyChecklistItemTitle` / `checklistItemTitleTooLong`.
* **Действие (одна ACID-транзакция):**
  1. Проверить владение `boardId` и принадлежность `listId` к `boardId`.
  2. Прочитать актуальные позиции карточек в `listId` (`ORDER BY position ASC, id ASC`), рассчитать `append` (с перенумерацией при зазоре `< 0.001`).
  3. Вставить карточку (`id`: UUID v4, `list_id: listId`, `title`, `description`, `position`, `created_at`: UTC мс).
  4. Для каждого элемента `checklistItems` (с индексом `i = 0..n-1`) в той же транзакции вставить строку `card_checklist_items` (`id`: новый UUID v4, `card_id`: созданный `id` карточки, нормализованный `title`, `is_completed`: `item.isCompleted`, `position`: `1024.0 * (i + 1)`).

### `updateCard(ownerId: UUID, boardId: UUID, cardId: UUID, title: string, description: string) -> Unit | KanbanFailure`
* **Валидация:** `title` -> `emptyTitle` / `titleTooLong`, затем `description` -> `descriptionTooLong`.
* **Действие:** обновить **только** `title` и `description` карточки `cardId` на доске `boardId`. `list_id`, `position`, `color_hex` и `created_at` не меняются.

### `updateCardColor(ownerId: UUID, boardId: UUID, cardId: UUID, colorHex: string?) -> Unit | KanbanFailure`
* **Валидация (до обращения к хранилищу):** если `colorHex != null`, `colorHex` строго входит в фиксированную палитру из 8 hex-цветов верхнего регистра -> иначе `invalidColor`.
* **Действие:** проверить владение `boardId` (`boardNotFound`) и принадлежность `cardId` к доске `boardId` (`cardNotFound`), обновить **только** `color_hex` карточки (`null` сбрасывает цвет). `list_id`, `title`, `description`, `position` и `created_at` не меняются.

### `deleteCard(ownerId: UUID, boardId: UUID, cardId: UUID) -> Unit | KanbanFailure`
* **Действие:** физически удалить карточку `cardId` на доске `boardId`. Позиции остальных карточек колонки не пересчитываются.

### `moveCard(ownerId: UUID, boardId: UUID, cardId: UUID, targetListId: UUID, targetIndex: int) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить владение `boardId` (`boardNotFound`), принадлежность `targetListId` к `boardId` (`listNotFound`) и принадлежность `cardId` к `boardId` (`cardNotFound`). Перенос между досками выполняется отдельной операцией `moveCardToBoard`.
  2. Прочитать актуальные карточки `targetListId` (`ORDER BY position ASC, id ASC`), исключить `cardId` (если перенос внутри той же колонки) и проверить `0 <= targetIndex <= neighbors.length`.
  3. Вычислить новую позицию (и при зазоре `< 0.001` — перенумерацию соседей целевой колонки с шагом `1024.0`, затем пересчёт новой позиции). Позиции исходной колонки (при переносе в другую колонку) не меняются.
  4. Записать новый `list_id` и `position` переносимой карточки (и новые позиции соседей целевой колонки при перенумерации). `cards.id` сохраняется, поэтому все пункты чек-листа остаются привязанными к карточке.

### `moveCardToBoard(ownerId: UUID, sourceBoardId: UUID, cardId: UUID, targetBoardId: UUID, targetListId: UUID) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить владение `sourceBoardId` (`boardNotFound`), владение `targetBoardId` (`boardNotFound`), принадлежность `targetListId` к `targetBoardId` (`listNotFound`) и принадлежность `cardId` к `sourceBoardId` (`cardNotFound`).
  2. Если `card.list_id == targetListId` -> вернуть `Unit` без записи в БД (no-op).
  3. Прочитать актуальные карточки `targetListId` (`ORDER BY position ASC, id ASC`) и вычислить позицию `append` по [ordering.md](kanban/ordering.md) (с перенумерацией при зазоре `< 0.001`).
  4. Обновить только `list_id` и `position` карточки (`id`, `title`, `description`, `color_hex`, `created_at` и пункты чек-листа сохраняются; позиции исходной колонки не пересчитываются).

### `copyCard(ownerId: UUID, sourceBoardId: UUID, cardId: UUID, targetBoardId: UUID, targetListId: UUID) -> KanbanCard | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить владение `sourceBoardId` (`boardNotFound`), владение `targetBoardId` (`boardNotFound`), принадлежность `targetListId` к `targetBoardId` (`listNotFound`) и принадлежность `cardId` к `sourceBoardId` (`cardNotFound`).
  2. Прочитать актуальные карточки `targetListId` (`ORDER BY position ASC, id ASC`) и вычислить позицию `append` по [ordering.md](kanban/ordering.md) (с перенумерацией при зазоре `< 0.001`).
  3. Вставить новую строку `cards` (`id`: новый UUID v4, `list_id: targetListId`, `title`, `description`, `color_hex` от исходной карточки, `position`, `created_at`: текущее время UTC в мс).
  4. В той же транзакции клонировать все пункты `card_checklist_items` исходной карточки (`ORDER BY position ASC, id ASC`) на новый `card_id`: для каждого пункта генерируется новый UUID v4 `id` и сохраняются `title`, `position` и `is_completed`. Исходная карточка и её чек-лист не изменяются.

### `addChecklistItem(ownerId: UUID, boardId: UUID, cardId: UUID, title: string) -> ChecklistItem | KanbanFailure`
* **Валидация (до обращения к хранилищу):** `title` после `trim` длиной `1..200` (`empty` -> `emptyChecklistItemTitle`, `> 200` -> `checklistItemTitleTooLong`).
* **Действие (одна ACID-транзакция):**
  1. Проверить владение `boardId` (`boardNotFound`) и принадлежность `cardId` к доске `boardId` (`cardNotFound`).
  2. Прочитать актуальные пункты `card_checklist_items` для `cardId` (`ORDER BY position ASC, id ASC`) и вычислить позицию `append` по [ordering.md](kanban/ordering.md) (с перенумерацией при зазоре `< 0.001`).
  3. Вставить строку `card_checklist_items` (`id`: UUID v4, `card_id: cardId`, нормализованный `title`, `is_completed: false`, `position`).

### `toggleChecklistItem(ownerId: UUID, boardId: UUID, cardId: UUID, itemId: UUID, isCompleted: bool) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить `boardId` (`boardNotFound`), `cardId` на доске (`cardNotFound`) и `itemId` на карточке (`checklistItemNotFound`).
  2. Обновить только `is_completed` пункта `itemId`. `title` и `position` сохраняются.

### `updateChecklistItemTitle(ownerId: UUID, boardId: UUID, cardId: UUID, itemId: UUID, title: string) -> Unit | KanbanFailure`
* **Валидация (до обращения к хранилищу):** `title` после `trim` длиной `1..200` (`empty` -> `emptyChecklistItemTitle`, `> 200` -> `checklistItemTitleTooLong`).
* **Действие (одна ACID-транзакция):**
  1. Проверить `boardId` (`boardNotFound`), `cardId` на доске (`cardNotFound`) и `itemId` на карточке (`checklistItemNotFound`).
  2. Обновить только `title` пункта `itemId`. `is_completed` и `position` сохраняются.

### `deleteChecklistItem(ownerId: UUID, boardId: UUID, cardId: UUID, itemId: UUID) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить `boardId` (`boardNotFound`), `cardId` на доске (`cardNotFound`) и `itemId` на карточке (`checklistItemNotFound`).
  2. Физически удалить пункт `itemId`. Позиции оставшихся пунктов чек-листа не пересчитываются.

### `reorderChecklistItems(ownerId: UUID, boardId: UUID, cardId: UUID, itemId: UUID, targetIndex: int) -> Unit | KanbanFailure`
* **Действие (одна ACID-транзакция):**
  1. Проверить `boardId` (`boardNotFound`), `cardId` на доске (`cardNotFound`) и `itemId` на карточке (`checklistItemNotFound`).
  2. Прочитать актуальные пункты `card_checklist_items` для `cardId` (`ORDER BY position ASC, id ASC`). Если `targetIndex == sourceIndex` -> вернуть `Unit` без записи в БД (no-op).
  3. Исключить `itemId`, проверить `0 <= targetIndex <= neighbors.length` (выход за диапазон отклоняется с откатом транзакции), вычислить новую позицию через [ordering.md](kanban/ordering.md) (с перенумерацией соседей при зазоре `< 0.001`) и записать обновлённые позиции.

---

## 4. Настройки и резервное копирование (`Settings / Backup`)

Настройки делятся на персональные настройки рабочего пространства пользователя (таблица `user_settings`, ключ `user_id`) и общесистемные настройки резервного копирования (таблица `backup_settings`, `id = 1`). Подробные сценарии и тексты UI заданы в [settings/spec.md](settings/spec.md).

### `loadUserPreferences(userId: UUID) -> UserPreferences | SettingsFailure` *(на клиенте с подпиской — поток `watchUserPreferences`)*
* **Действие:** прочитать строку из `user_settings` для `userId`; при отсутствии строки вернуть значения по умолчанию (`showTodayBoard = false`). При ошибке БД -> `SettingsFailure.databaseFailure`.

### `setShowTodayBoard(userId: UUID, enabled: bool) -> Unit | SettingsFailure`
* **Действие:** атомарно записать (upsert) строку `(user_id = userId, show_today_board = enabled)` в `user_settings`. Не зависит от состояния `backup_settings`. При ошибке БД -> `SettingsFailure.databaseFailure`.

### `loadBackupSettings() -> BackupSettings | BackupFailure`
* **Действие:** прочитать единственную строку из `backup_settings`; при отсутствии строки вернуть значения по умолчанию (`isEnabled = false`, `directoryPath = ''`, `backupOnStartup = false`, `retentionDays = 30`). При ошибке БД -> `databaseFailure`.

### `saveBackupSettings(isEnabled: bool, directoryPath: string, backupOnStartup: bool, retentionDaysInput: string) -> BackupSettings | BackupFailure`
* **Валидация (до обращения к хранилищу):**
  * Если `isEnabled == true`:
    1. `directoryPath` после `trim`: непустая (иначе `emptyDirectoryPath`), длина `<= 4096`, начинается с `/`, без `\u0000` (иначе `invalidDirectoryPath`).
    2. `retentionDaysInput` после `trim`: целое число `1..3650` (иначе `invalidRetentionDays`).
  * Если `isEnabled == false`: ранее сохранённые значения `directoryPath`, `backupOnStartup` и `retentionDays` не сбрасываются; при валидном `retentionDaysInput` оно сохраняется, иначе остаётся предыдущее валидное значение.
* **Действие:** атомарно записать (upsert) строку `id = 1` в `backup_settings`. При ошибке БД -> `databaseFailure`.

### `runManualBackup() -> BackupResult | BackupFailure`
* **Действие:**
  1. Если уже выполняется другое резервное копирование -> `backupAlreadyInProgress`.
  2. Загрузить настройки; если `isEnabled == false` -> `backupDisabled`.
  3. Проверить `directoryPath` и `retentionDays`; выполнить копирование `app.db` через SQLite Online Backup API с проверкой `PRAGMA quick_check` на `.tmp` и атомарным переименованием.
  4. **Строго после успеха** удалить копии текущего префикса старше `retentionDays` суток.

### `runStartupBackupIfEnabled() -> BackupResult? | BackupFailure`
* **Действие:** загрузить настройки; если `isEnabled == false` или `backupOnStartup == false` -> вернуть `null` без побочных эффектов. Иначе выполнить тот же конвейер резервного копирования и очистки устаревших копий, что и `runManualBackup`, не прерывая запуск приложения при сбое.

### `restoreFromBackup(backupFilePath: string) -> RestoreResult | BackupFailure`
* **Валидация (до обращения к файловой системе):**
  1. `backupFilePath` после `trim`: непустая (иначе `emptyRestoreFilePath`), длина `<= 4096`, начинается с `/`, без `\u0000` (иначе `invalidRestoreFilePath`).
* **Действие:**
  1. Если уже выполняется резервное копирование -> `backupAlreadyInProgress`; если уже выполняется восстановление -> `restoreAlreadyInProgress`.
  2. Проверить, что путь (с учётом канонизации и симлинков) не совпадает с активным `app.db` (иначе `cannotRestoreFromActiveDatabase`).
  3. Вне главного UI-изолята: проверить существование (`restoreFileNotFound`), тип/доступность (`restoreFileNotAccessible`), непустоту и целостность (`PRAGMA quick_check`), `PRAGMA user_version` (`1..latestSchemaVersion`; выше -> `unsupportedBackupSchemaVersion`), таблицы/колонки Desks и `PRAGMA foreign_key_check` (иначе `invalidBackupFile`), скопировать через SQLite Online Backup API во временный `.tmp` (`0600`).
  4. При `user_version < latestSchemaVersion` мигрировать `.tmp` до актуальной схемы и повторно верифицировать.
  5. Сохранить защитную копию текущей `app.db` (`app.db.pre-restore-<UTC>`), выполнить атомарную замену с удалением старых sidecar-файлов и живой перезагрузкой (или откатом из `pre-restore` при ошибке замены -> `restoreFailed`).

---

## 5. Каталог ошибок и соответствие HTTP-статусам (для веб-адаптера)

| Ошибка | Сообщение UI (RU) | HTTP-статус (Web) |
| --- | --- | --- |
| `AuthFailure.invalidEmail` | Введите корректный email | `422` |
| `AuthFailure.invalidPassword` | Пароль должен быть от 8 до 128 символов | `422` |
| `AuthFailure.passwordMismatch` | Пароли не совпадают | `422` |
| `AuthFailure.emailAlreadyInUse` | Этот email уже зарегистрирован | `409` |
| `AuthFailure.invalidCredentials` | Неверный email или пароль | `401` |
| `AuthFailure.registrationSessionFailure` | Аккаунт создан, но сессия не сохранена. Войдите с теми же данными. | `201` / `500` *(предупреждение + `/login`)* |
| `AuthFailure.storageFailure` | Не удалось изменить сохранённую сессию | `500` |
| `AuthFailure.storageReadFailure` | Не удалось восстановить сессию | `500` |
| `AuthFailure.databaseFailure` | Не удалось выполнить операцию с данными | `500` |
| `KanbanFailure.emptyTitle` | Название не может быть пустым | `422` |
| `KanbanFailure.titleTooLong` | Название не может быть длиннее 100 символов | `422` |
| `KanbanFailure.descriptionTooLong` | Описание не может быть длиннее 2000 символов | `422` |
| `KanbanFailure.invalidColor` | Выберите цвет из палитры | `422` |
| `KanbanFailure.boardNotFound` | Доска не найдена | `404` |
| `KanbanFailure.listNotFound` | Колонка не найдена | `404` |
| `KanbanFailure.cardNotFound` | Карточка не найдена | `404` |
| `KanbanFailure.emptyChecklistItemTitle` | Текст пункта чек-листа не может быть пустым | `422` |
| `KanbanFailure.checklistItemTitleTooLong` | Текст пункта чек-листа не может быть длиннее 200 символов | `422` |
| `KanbanFailure.checklistItemNotFound` | Пункт чек-листа не найден | `404` |
| `KanbanFailure.databaseFailure` | Не удалось сохранить изменения | `500` |
| `BackupFailure.backupDisabled` | Резервное копирование отключено | `409` |
| `BackupFailure.emptyDirectoryPath` | Укажите каталог для резервных копий | `422` |
| `BackupFailure.invalidDirectoryPath` | Укажите корректный абсолютный путь к каталогу | `422` |
| `BackupFailure.invalidRetentionDays` | Укажите срок хранения от 1 до 3650 дней | `422` |
| `BackupFailure.directoryNotAccessible` | Не удалось открыть или создать каталог резервных копий | `500` |
| `BackupFailure.backupAlreadyInProgress` | Резервное копирование уже выполняется | `409` |
| `BackupFailure.backupFailed` | Не удалось создать резервную копию базы данных | `500` |
| `BackupFailure.databaseFailure` | Не удалось сохранить или прочитать настройки | `500` |
| `BackupFailure.emptyRestoreFilePath` | Укажите файл резервной копии | `422` |
| `BackupFailure.invalidRestoreFilePath` | Укажите корректный абсолютный путь к файлу | `422` |
| `BackupFailure.restoreFileNotFound` | Выбранный файл резервной копии не найден | `404` |
| `BackupFailure.restoreFileNotAccessible` | Не удалось прочитать выбранный файл резервной копии | `500` |
| `BackupFailure.cannotRestoreFromActiveDatabase` | Нельзя восстановить базу данных из текущего рабочего файла | `422` |
| `BackupFailure.invalidBackupFile` | Выбранный файл не является корректной резервной копией Desks | `422` |
| `BackupFailure.unsupportedBackupSchemaVersion` | Резервная копия создана более новой версией Desks. Обновите приложение. | `422` |
| `BackupFailure.restoreAlreadyInProgress` | Восстановление базы данных уже выполняется | `409` |
| `BackupFailure.restoreFailed` | Не удалось восстановить базу данных из резервной копии | `500` |
| `SettingsFailure.databaseFailure` | Не удалось сохранить или прочитать настройки | `500` |
