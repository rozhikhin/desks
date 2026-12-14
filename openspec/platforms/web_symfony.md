# Профиль платформы: Web (PHP Symfony)

Этот документ описывает целевую архитектуру и платформенные решения для переноса **Desks** в веб-приложение на **PHP Symfony**, реализующее те же продуктовые правила ([openspec/project.md](../project.md)), сценарии ([openspec/specs/](../specs/)), контракты операций ([use_cases.md](../specs/use_cases.md)) и схему данных ([data_model.md](../specs/data_model.md)), что и десктопный клиент.

## 1. Рекомендуемый стек

* **Язык и фреймворк:** PHP 8.3+, Symfony 7.x / 8.x (Full-stack WebApp или Backend + API).
* **База данных и ORM:** PostgreSQL 16+ (рекомендуется для строгих транзакционных блокировок и `citext`/индексов выражений) или MySQL 8.0+; Doctrine ORM 3 + Doctrine Migrations (`schemaVersion` в таблице версий миграций Doctrine).
* **UI-слой (рекомендуемый вариант по умолчанию):** Twig + **Symfony UX Turbo** (Turbo Drive + Turbo Frames / Streams) + Stimulus + лёгкий клиентский DnD-контроллер (например, SortableJS), передающий на сервер только `targetIndex`.
  * *Альтернатива:* Symfony JSON API (те же Use Cases) + SPA (React/Vue/HTMX) — выбирается, если требуется отдельный фронтенд. В обоих вариантах все расчёты позиций и проверки владения остаются на сервере.
* **Локализация и тексты:** `default_locale: ru`; сообщения ошибок и пустых состояний 1-в-1 соответствуют таблицам в `openspec/specs/` и [use_cases.md](../specs/use_cases.md).
* **Тестирование:** PHPUnit (`Unit` + `Integration` против тестовой БД PostgreSQL/SQLite + `WebTestCase` функциональные тесты).

## 2. Маппинг слоёв (DDD / Clean Architecture)

Рекомендуется сохранить те же ограниченные контексты `Auth` и `Kanban`, что и в Flutter-клиенте:

```text
src/
├── Shared/
│   ├── Domain/                # EmailAddress (или UniqueId UUID v4), ValueObject-исключения, ClockInterface
│   └── Infrastructure/
│       └── Persistence/       # Doctrine custom types (UuidType, UtcMillisecondsType)
├── Auth/
│   ├── Domain/                # User, EmailAddress, Password, AuthFailure, UserRepositoryInterface
│   ├── Application/           # RegisterUserHandler, LoginHandler, LogoutHandler (или AuthService)
│   ├── Infrastructure/        # DoctrineUserRepository, LegacyPbkdf2PasswordHasher (опционально)
│   └── UI/Http/               # AuthController (/login, /register, /logout), Form/Request DTO
└── Kanban/
    ├── Domain/                # Board, BoardList, KanbanCard, BoardColor, Title/Description, PositionCalculator, KanbanFailure
    ├── Application/           # BoardsService, BoardDetailService (или CQRS Command/Query handlers)
    ├── Infrastructure/        # DoctrineKanbanRepository (транзакции + row locking)
    └── UI/Http/               # BoardController, BoardListController, CardController, BoardVoter, Twig/Turbo templates
```

## 3. Адаптация аутентификации и веб-безопасности

В отличие от локального десктопа (один ключ в GNOME Keyring и один пользователь ОС), веб-версия работает в многопользовательской недоверенной среде HTTP:

* **Сессии (`config/packages/security.yaml`):**
  * Stateful HTTP-сессии Symfony через `HttpOnly`, `Secure`, `SameSite=Lax` cookies (для API-клиента при необходимости — токен/сессия на том же домене).
  * Заменяет десктопное хранилище `current_user_id`; проверка `getCurrentUser` на каждом HTTP-запросе выполняется стандартным фаерволом Symfony (`#[IsGranted('IS_AUTHENTICATED_FULLY')]` для `/boards*`).
  * Если сессия уже недействительна или пользователь удалён из БД между запросами (`UserProvider` не находит строку), Symfony очищает сессию и редиректит на `/login` (аналог сценария «Пользователь уже удалён из базы»).
* **Хеширование паролей (`security.password_hashers`):**
  * Для новых регистраций использовать `algorithm: auto` (`argon2id` / `bcrypt`) через Symfony `UserPasswordHasherInterface`. Формат колонки `users.password_hash` в вебе не привязан к `pbkdf2_sha256$...` (если не требуется обратная совместимость).
  * **Миграция данных из desktop `app.db` (опционально):** подключить кастомный `PasswordHasherInterface` с алгоритмом `pbkdf2_sha256` (`hash_pbkdf2('sha256', ...)`, потолок итераций `1_000_000`, `hash_equals`), сконфигурированный как `migrate_from` в `security.yaml`, чтобы импортированные пользователи прозрачно перехешировались в Argon2id при первом входе.
* **Timing-safe вход:** при неизвестном email Symfony `DaoAuthenticationProvider` / кастомный сервис всё равно выполняет фиктивную проверку хеша (для защиты от перебора существующих email), возвращая `invalidCredentials` («Неверный email или пароль»).
* **Защита от перебора и автоматизации:** подключить `symfony/rate-limiter` (`login_throttling` и отдельный лимитер на `POST /register`).
* **CSRF и XSS:**
  * Обязательная проверка CSRF-токенов на всех мутирующих запросах (`POST`, `PATCH`, `DELETE`, включая `/logout`).
  * Автоэкранирование Twig (`{{ card.title }}`, `{{ card.description }}`) обязательно — поля карточек и досок никогда не выводятся через `|raw`.
  * Рекомендуемый `Content-Security-Policy` без `unsafe-inline` для скриптов.

## 4. Авторизация, защита от IDOR и маршруты

* **Валидация параметров пути:** параметры `{boardId}`, `{listId}`, `{cardId}` в атрибутах `#[Route]` ограничиваются регулярным выражением UUID (`requirements: ['boardId' => '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}']`); невалидный `boardId` на `/boards/{boardId}` возвращает redirect на `/boards` (для HTML) или `404`/`400` (для API).
* **Проверка владения (`BoardVoter`):** каждый endpoint проверяет принадлежность ресурса текущему пользователю (`board.ownerId === currentUser.id`).
  * **Анти-IDOR инвариант:** при попытке обратиться к чужой доске, чужой колонке или карточке система возвращает **`404 Not Found`** (а не `403 Forbidden`), чтобы не раскрывать существование чужих UUID — это в точности соответствует `KanbanFailure.boardNotFound` / `listNotFound` / `cardNotFound` в `openspec/specs/kanban/`.

### Таблица маршрутов и маппинга HTTP

| Операция (`use_cases.md`) | HTTP метод и путь | Успех | Типичные ошибки и статусы |
| --- | --- | --- | --- |
| Redirect корня `/` | `GET /` | `302 -> /boards` или `/login` | — |
| Форма и отправка входа | `GET /login`, `POST /login` | `303 -> /boards` | `422` (`invalidEmail`, `invalidPassword`), `401` (`invalidCredentials`), `429` (rate limit) |
| Форма и регистрация | `GET /register`, `POST /register` | `303 -> /boards` | `422` (`invalidEmail`, `invalidPassword`, `passwordMismatch`), `409` (`emailAlreadyInUse`) |
| Выход | `POST /logout` | `303 -> /login` | `400`/`403` (неверный CSRF) |
| Список досок (`listBoards`) | `GET /boards` | `200 OK` | `302 -> /login` (без сессии) |
| Виртуальная доска «Сегодня» (`getTodayBoard`) | `GET /boards/today` *(приоритет выше `/boards/{boardId}`)* | `200 OK` (или `302 -> /boards` при выключенной настройке) | `302 -> /login` (без сессии) |
| Настройка «Формировать список Сегодня» (`setShowTodayBoard`) | `PATCH /settings/preferences` | `200` / `303` | `500` (`SettingsFailure.databaseFailure`), `302 -> /login` |
| Доски и колонки для выбора (`listBoardsWithLists`) | `GET /boards/with-lists` | `200 OK` | `302 -> /login` (без сессии) |
| Создание доски (`createBoard`) | `POST /boards` | `303 -> /boards` (или `201` / Turbo Stream) | `422` (`emptyTitle`, `titleTooLong`, `invalidColor`) |
| Просмотр доски (`getBoardDetail`) | `GET /boards/{boardId}` | `200 OK` | `404` / redirect `/boards` (`boardNotFound`), `302 -> /login` |
| Переименование доски (`renameBoard`) | `PATCH /boards/{boardId}` | `200` / `303` | `422` (`emptyTitle`, `titleTooLong`), `404` (`boardNotFound`) |
| Изменение цвета доски (`updateBoardColor`) | `PATCH /boards/{boardId}/color` | `200` / `303` | `422` (`invalidColor`), `404` (`boardNotFound`) |
| Перестановка доски (`reorderBoards`) | `PUT /boards/{boardId}/position` | `200` / `204` | `422` (`targetIndex` вне диапазона), `404` (`boardNotFound`) |
| Удаление доски (`deleteBoard`) | `DELETE /boards/{boardId}` | `303 -> /boards` / `204` | `404` (`boardNotFound`) |
| Создание колонки (`createList`) | `POST /boards/{boardId}/lists` | `201` / `303` / Turbo Stream | `422` (`emptyTitle`, `titleTooLong`), `404` (`boardNotFound`) |
| Переименование колонки (`renameList`) | `PATCH /boards/{boardId}/lists/{listId}` | `200` / `303` | `422`, `404` (`boardNotFound`, `listNotFound`) |
| Изменение цвета колонки (`updateListColor`) | `PATCH /boards/{boardId}/lists/{listId}/color` | `200` / `303` | `422` (`invalidColor`), `404` (`boardNotFound`, `listNotFound`) |
| Перестановка колонок (`reorderLists`) | `PUT /boards/{boardId}/lists/{listId}/position` | `200` / `204` | `422` (`targetIndex` вне диапазона), `404` (`boardNotFound`, `listNotFound`) |
| Удаление колонки (`deleteList`) | `DELETE /boards/{boardId}/lists/{listId}` | `204` / `303` | `404` (`boardNotFound`, `listNotFound`) |
| Создание карточки (`createCard`) | `POST /boards/{boardId}/lists/{listId}/cards` *(опционально `checklistItems[]`)* | `201` / `303` / Turbo Stream | `422` (`emptyTitle`, `titleTooLong`, `descriptionTooLong`, `emptyChecklistItemTitle`, `checklistItemTitleTooLong`), `404` (`boardNotFound`, `listNotFound`) |
| Редактирование карточки (`updateCard`) | `PATCH /boards/{boardId}/cards/{cardId}` | `200` / `303` | `422`, `404` (`boardNotFound`, `cardNotFound`) |
| Изменение цвета карточки (`updateCardColor`) | `PATCH /boards/{boardId}/cards/{cardId}/color` | `200` / `303` | `422` (`invalidColor`), `404` (`boardNotFound`, `cardNotFound`) |
| Перемещение карточки (`moveCard`) | `PUT /boards/{boardId}/cards/{cardId}/position` | `200` / `204` | `422` (`targetIndex` вне диапазона), `404` (`boardNotFound`, `listNotFound`, `cardNotFound`) |
| Перенос карточки между досками (`moveCardToBoard`) | `POST /boards/{boardId}/cards/{cardId}/move` | `200` / `303` | `404` (`boardNotFound`, `listNotFound`, `cardNotFound`) |
| Копирование карточки (`copyCard`) | `POST /boards/{boardId}/cards/{cardId}/copy` | `201` / `303` | `404` (`boardNotFound`, `listNotFound`, `cardNotFound`) |
| Удаление карточки (`deleteCard`) | `DELETE /boards/{boardId}/cards/{cardId}` | `204` / `303` | `404` (`boardNotFound`, `cardNotFound`) |
| Добавление пункта чек-листа (`addChecklistItem`) | `POST /boards/{boardId}/cards/{cardId}/checklist-items` | `201` / `303` / Turbo Stream | `422` (`emptyChecklistItemTitle`, `checklistItemTitleTooLong`), `404` (`boardNotFound`, `cardNotFound`) |
| Изменение пункта чек-листа (`toggleChecklistItem`, `updateChecklistItemTitle`) | `PATCH /boards/{boardId}/cards/{cardId}/checklist-items/{itemId}` | `200` / `303` | `422` (`emptyChecklistItemTitle`, `checklistItemTitleTooLong`), `404` (`boardNotFound`, `cardNotFound`, `checklistItemNotFound`) |
| Перестановка пунктов чек-листа (`reorderChecklistItems`) | `PUT /boards/{boardId}/cards/{cardId}/checklist-items/{itemId}/position` | `200` / `204` | `422` (`targetIndex` вне диапазона), `404` (`boardNotFound`, `cardNotFound`, `checklistItemNotFound`) |
| Удаление пункта чек-листа (`deleteChecklistItem`) | `DELETE /boards/{boardId}/cards/{cardId}/checklist-items/{itemId}` | `204` / `303` | `404` (`boardNotFound`, `cardNotFound`, `checklistItemNotFound`) |

## 5. Конкурентность, транзакции и перестановка позиций

На десктопе последовательность операций в рамках одной открытой доски гарантируется очередью UI (`sequential()`). В вебе один пользователь может открыть две вкладки или отправить два быстрых AJAX/Turbo-запроса параллельно:

* **Пессимистичная блокировка родительской доски / владельца:** все операции изменения порядка и добавления в конец (`createList`, `reorderLists`, `createCard`, `moveCard`, `addChecklistItem`, `reorderChecklistItems`) должны выполняться внутри одной транзакции БД (`$entityManager->wrapInTransaction(...)`) с захватом блокировки строки `boards` (`SELECT id FROM boards WHERE id = :boardId AND owner_id = :ownerId FOR UPDATE`). Для `createBoard`, `reorderBoards`, `moveCardToBoard` и `copyCard` транзакция блокирует затронутые доски пользователя в детерминированном порядке (`ORDER BY id ASC FOR UPDATE`) или строку `users` владельца, чтобы исключить гонки пересчёта позиций и взаимные блокировки (deadlock).
* **Точность чисел с плавающей запятой:** использовать IEEE-754 `DOUBLE PRECISION` (PostgreSQL) / `DOUBLE` (MySQL 8+), а не `FLOAT(24)`, чтобы порог зазора `0.001` и деление пополам вели себя идентично `double` в Dart и `REAL` в SQLite.
* **Переносимость длины строк:**
  * В PHP использовать `mb_strlen($value, 'UTF-8')` (подсчёт Unicode code points), в отличие от `String.length` (UTF-16) в Dart. Для символов BMP (латиница, кириллица, базовые символы) значения полностью совпадают; для суррогатных пар (часть эмодзи вне BMP) PHP и БД PostgreSQL `varchar(N)` считают 1 символ как 1, тогда как Dart `String.length` — как 2.

## 6. Реактивность и веб-UX

* **DnD и автопрокрутка:** клиентский Stimulus-контроллер (например, на базе SortableJS) после `drop` вычисляет `targetIndex` (в целевом контейнере без перетаскиваемого элемента; если положение не изменилось — запрос на сервер не отправляется, как в сценарии «Перенос на прежнее место») и отправляет JSON/Turbo `PUT`. На время сетевого запроса в UI показывается оптимистичный порядок; при ошибке ответа (`4xx`/`5xx`) порядок откатывается и выводится «Не удалось сохранить изменения».
* **Блокировка диалогов при отправке:** Stimulus/Turbo отключает кнопки отправки и «Отмена» и игнорирует `Escape` на время `turbo:submit-start` -> `turbo:submit-end`.
* **Превью описания карточки:** на плитке обрезать описание CSS-правилом `-webkit-line-clamp: 2` (`line-clamp: 2; overflow: hidden;`).
* **Синхронизация нескольких вкладок (опционально):** при необходимости live-обновлений между вкладками подключается Symfony Mercure (публикация события обновления доски в приватный топик `/boards/{boardId}` после коммита транзакции).

## 7. Тестирование соответствия контракту (Conformance Tests)

Перед релизом Symfony-реализация обязана проходить:

1. **Единые фикстуры (`PHPUnit`):**
   * тест валидаторов, читающий [openspec/fixtures/validation_vectors.json](../fixtures/validation_vectors.json);
   * тест `PositionCalculator`, читающий [openspec/fixtures/ordering_vectors.json](../fixtures/ordering_vectors.json).
2. **Интеграционные и `WebTestCase`-тесты:**
   * каждый тест-метод/группа ссылается на соответствующий `Requirement` / `Scenario` из `openspec/specs/` (включая защиту от IDOR `404`, перенумерацию, конкурентный `moveCard` и каскадное удаление).
