# Логическая модель данных

Этот документ задаёт переносимую схему данных Desks (сущности, связи, ограничения, индексы и сортировки), общую для локального SQLite-хранилища (Flutter) и серверной СУБД (PostgreSQL / MySQL в PHP Symfony).

## 1. ER-диаграмма

```mermaid
erDiagram
    USERS ||--o{ BOARDS : owns
    USERS ||--o| USER_SETTINGS : configures
    BOARDS ||--o{ BOARD_LISTS : contains
    BOARD_LISTS ||--o{ CARDS : contains
    CARDS ||--o{ CARD_CHECKLIST_ITEMS : contains

    USERS {
        uuid id PK
        string email UK "UNIQUE case-insensitive"
        string password_hash
        int64 created_at "UTC ms"
    }

    USER_SETTINGS {
        uuid user_id PK,FK "CASCADE"
        bool show_today_board "DEFAULT 0"
    }

    BOARDS {
        uuid id PK
        uuid owner_id FK "CASCADE"
        string title
        string color_hex
        float64 position "position > 0"
        int64 created_at "UTC ms"
    }

    BOARD_LISTS {
        uuid id PK
        uuid board_id FK "CASCADE"
        string title
        float64 position "position > 0"
        string color_hex "NULLABLE"
    }

    CARDS {
        uuid id PK
        uuid list_id FK "CASCADE"
        string title
        text description "DEFAULT ''"
        float64 position "position > 0"
        string color_hex "NULLABLE"
        int64 created_at "UTC ms"
    }

    CARD_CHECKLIST_ITEMS {
        uuid id PK
        uuid card_id FK "CASCADE"
        string title
        bool is_completed "DEFAULT 0"
        float64 position "position > 0"
    }

    BACKUP_SETTINGS {
        int id PK "CHECK (id = 1)"
        bool is_enabled "DEFAULT 0"
        text directory_path "DEFAULT ''"
        bool backup_on_startup "DEFAULT 0"
        int retention_days "DEFAULT 30 (1..3650)"
    }
```

## 2. Портативный SQL-контракт (эталон)

```sql
CREATE TABLE users (
  id            VARCHAR(36) PRIMARY KEY,
  email         VARCHAR(254) NOT NULL,
  password_hash TEXT NOT NULL,
  created_at    BIGINT NOT NULL
);

-- Уникальность email без учёта регистра обязательна
-- SQLite: UNIQUE COLLATE NOCASE
-- PostgreSQL: CREATE UNIQUE INDEX uq_users_email_lower ON users (LOWER(email)) или тип CITEXT
-- MySQL 8+: COLLATION utf8mb4_unicode_ci

CREATE TABLE boards (
  id         VARCHAR(36) PRIMARY KEY,
  owner_id   VARCHAR(36) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title      VARCHAR(100) NOT NULL,
  color_hex  CHAR(7) NOT NULL,
  position   DOUBLE PRECISION NOT NULL CHECK (position > 0),
  created_at BIGINT NOT NULL
);

CREATE INDEX idx_boards_owner_pos ON boards (owner_id, position, id);

CREATE TABLE board_lists (
  id        VARCHAR(36) PRIMARY KEY,
  board_id  VARCHAR(36) NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
  title     VARCHAR(100) NOT NULL,
  position  DOUBLE PRECISION NOT NULL CHECK (position > 0),
  color_hex CHAR(7) NULL
);

CREATE INDEX idx_lists_board_pos ON board_lists (board_id, position);

CREATE TABLE cards (
  id          VARCHAR(36) PRIMARY KEY,
  list_id     VARCHAR(36) NOT NULL REFERENCES board_lists(id) ON DELETE CASCADE,
  title       VARCHAR(100) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  position    DOUBLE PRECISION NOT NULL CHECK (position > 0),
  color_hex   CHAR(7) NULL,
  created_at  BIGINT NOT NULL
);

CREATE INDEX idx_cards_list_pos ON cards (list_id, position);

CREATE TABLE card_checklist_items (
  id           VARCHAR(36) PRIMARY KEY,
  card_id      VARCHAR(36) NOT NULL REFERENCES cards(id) ON DELETE CASCADE,
  title        VARCHAR(200) NOT NULL,
  is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
  position     DOUBLE PRECISION NOT NULL CHECK (position > 0)
);

CREATE INDEX idx_checklist_items_card_pos ON card_checklist_items (card_id, position, id);

CREATE TABLE backup_settings (
  id                INTEGER PRIMARY KEY CHECK (id = 1),
  is_enabled        INTEGER NOT NULL DEFAULT 0 CHECK (is_enabled IN (0, 1)),
  directory_path    TEXT NOT NULL DEFAULT '',
  backup_on_startup INTEGER NOT NULL DEFAULT 0 CHECK (backup_on_startup IN (0, 1)),
  retention_days    INTEGER NOT NULL DEFAULT 30 CHECK (retention_days >= 1 AND retention_days <= 3650)
);

CREATE TABLE user_settings (
  user_id          VARCHAR(36) PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  show_today_board INTEGER NOT NULL DEFAULT 0 CHECK (show_today_board IN (0, 1))
);
```

## 3. Сравнение диалектов и драйверов

| Аспект | SQLite (Desktop / Flutter Drift) | PostgreSQL 16+ (Web / Symfony) | MySQL 8+ (Web / Symfony) |
| --- | --- | --- | --- |
| UUID (`id`, `*_id`) | `TEXT` (36 символов) | `UUID` или `CHAR(36)` | `CHAR(36)` / `BINARY(16)` |
| Регистронезависимый email | `TEXT NOT NULL UNIQUE COLLATE NOCASE` | `CITEXT UNIQUE` или `UNIQUE (LOWER(email))` | `VARCHAR(254)` + `utf8mb4_0900_ai_ci` / `unicode_ci` |
| Позиция (`position`) | `REAL` (64-bit IEEE-754) | `DOUBLE PRECISION` | `DOUBLE` (64-bit) |
| Время (`created_at`) | `INTEGER` (Unix ms UTC) | `BIGINT` (Unix ms UTC) или `TIMESTAMPTZ` | `BIGINT` (Unix ms UTC) |
| Внешние ключи | `PRAGMA foreign_keys = ON` при каждом открытии | Включены по умолчанию | InnoDB, включены по умолчанию |
| Защита от гонок DnD | Очередь UI (`sequential()`) + `PRAGMA busy_timeout = 5000` | `SELECT ... FROM boards ... FOR UPDATE` в транзакции | `SELECT ... FROM boards ... FOR UPDATE` в транзакции |
| Схема / миграции | `AppDatabase.latestSchemaVersion` + `drift_schemas/` | Doctrine Migrations | Doctrine Migrations |

## 4. Канонические сортировки и инварианты чтения

* **Доски пользователя:** `WHERE owner_id = :ownerId ORDER BY position ASC, id ASC`.
* **Колонки доски:** `WHERE board_id = :boardId ORDER BY position ASC, id ASC`.
* **Карточки колонки:** `WHERE list_id = :listId ORDER BY position ASC, id ASC`.
* **Пункты чек-листа карточки:** `WHERE card_id = :cardId ORDER BY position ASC, id ASC`.
* **Проекция виртуальной доски «Сегодня»:** формируется динамически поверх `boards`, `board_lists`, `cards` и `card_checklist_items` без отдельной таблицы; доски берутся в порядке `position ASC, id ASC` для текущего `owner_id`, колонки сопоставляются в коде приложения (`title.trim().toLowerCase() == 'в работе'`, чтобы гарантировать регистронезависимость кириллицы независимо от локали СУБД), при нескольких подходящих колонках на одной доске карточки объединяются в порядке `board_lists.position ASC, board_lists.id ASC`, затем `cards.position ASC, cards.id ASC`, а доски без карточек «В работе» пропускаются; для отобранных карточек загружаются пункты их чек-листов.
* **Персональные настройки пользователя:** при отсутствии строки в `user_settings` для `user_id` возвращаются значения по умолчанию (`show_today_board = false`).
* Ограничения `UNIQUE` на `position` намеренно нет — при совпадении чисел стабильный порядок гарантирует тай-брейк `id ASC`.
* Инвариант `position > 0` и конечность числа (`isFinite`) соблюдаются всегда; перенумерация и вставка выполняются атомарно в одной ACID-транзакции.
* В SQLite / Drift колонка `boards.position` технически объявлена с `DEFAULT 1024.0` исключительно для того, чтобы нереструктурирующий `ALTER TABLE boards ADD COLUMN position REAL NOT NULL` прошёл при миграции `v3 → v4` (сразу за ним выполняется `ROW_NUMBER()`-бэкфилл); прикладной код при вставке новой доски всегда обязан передавать явную позицию из `PositionCalculator`.
