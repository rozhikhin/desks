# Desks — Инструкции для ИИ-агентов (AGENTS.md)

Эти правила обязательны для всех ИИ-агентов, работающих с репозиторием **Desks**.

## 1. Единый источник правды (SDD / OpenSpec)

* Продуктовые правила, границы MVP, валидация, математика позиций, контракты операций, логическая модель данных и точные русские тексты UI заданы в `openspec/project.md`, `openspec/specs/` и `openspec/fixtures/`. Прочитайте соответствующую спецификацию до внесения правок в код.
* Платформенные профили находятся в `openspec/platforms/linux_flutter.md` (действующий десктопный профиль Ubuntu / Flutter / SQLite / `.deb`) и `openspec/platforms/web_symfony.md` (целевой веб-профиль).
* Техническая архитектура Flutter/DDD описана в `desks_flutter.md`, декомпозиция задач — в `openspec/tasks.md`. При любом расхождении приоритет имеет `openspec/`.
* Запрещено молча отклоняться от `openspec/`; при изменении контракта сначала оформите change proposal в `openspec/changes/`.

## 2. Обязательная синхронизация всех видов документации

> **КРИТИЧЕСКОЕ ПРАВИЛО:** при внесении **любых** изменений в проект (код, UI, валидация, схема БД, зависимости, сборка, упаковка, релиз, добавление платформ) ИИ-агент **обязан** обновить **все затронутые типы и форматы документации** в рамках той же задачи. Задача **не считается завершённой**, если какой-либо вид документации (включая `.pdf`, скриншоты или диаграммы) остался устаревшим.

Проверьте и обновите каждый применимый слой документации:

1. **Спецификации OpenSpec:** `openspec/changes/`, `openspec/project.md`, `openspec/specs/`, `openspec/fixtures/`, `openspec/platforms/`, `openspec/tasks.md`.
2. **Корневая и сборочная документация:** `README.md`, `CHANGELOG.md`, `desks_flutter.md`, `linux/packaging/deb.md`, `docs/README.md`.
3. **Руководство пользователя (по всем затронутым платформам, `.md` и `.pdf`):**
   * `docs/user/<platform>/user-guide.md`
   * `docs/user/<platform>/user-guide.pdf` *(текущая платформа: `linux-deb`)*
4. **Руководство разработчика (по всем затронутым платформам, `.md` и `.pdf`):**
   * `docs/developer/<platform>/developer-guide.md`
   * `docs/developer/<platform>/developer-guide.pdf` *(текущая платформа: `linux-deb`)*
5. **Скриншоты интерфейса и диаграммы:**
   * При любых изменениях экранов, диалогов, цветов, текстов UI или навигации — обновите (при необходимости) `tool/capture_screenshots_test.dart` и перегенерируйте скриншоты `docs/screenshots/<platform>/*.png`.
   * При изменениях архитектуры DDD или схемы БД — обновите `tool/generate_diagrams.py` и перегенерируйте `docs/assets/diagrams/*.png`.
6. **Обязательная пересборка `.pdf`:**
   * После правок в `.md`, скриншотах или диаграммах обязательно выполните:
     * `./tool/build_docs.sh` — пересборка диаграмм и всех `.pdf` из `.md`;
     * `./tool/build_docs.sh --with-screenshots` — полная пересборка вместе со скриншотами Flutter UI (при изменениях интерфейса).
   * Никогда не коммитьте и не сдавайте изменения в `.md` без синхронно пересобранных `.pdf`.

### Матрица «изменение → что обновлять»

* **Поведение, валидация, тексты ошибок, новые функции:** `openspec/`, `CHANGELOG.md`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`, при изменении UI — скриншоты.
* **UI, диалоги, макеты, темы, иконки:** перегенерация скриншотов (`docs/screenshots/<platform>/`), `docs/user/<platform>/user-guide.{md,pdf}`, `CHANGELOG.md`.
* **Архитектура, слои DDD, DI, тесты, CI, инструменты:** `desks_flutter.md`, `docs/assets/diagrams/`, `docs/developer/<platform>/developer-guide.{md,pdf}`, `README.md`.
* **Схема БД (`schemaVersion`), `DatabaseBootstrap`, пути хранения:** `openspec/specs/data_model.md`, `openspec/platforms/`, `drift_schemas/`, `CHANGELOG.md`, `docs/assets/diagrams/`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`.
* **Сборка, установка, обновление, откат, удаление пакетов:** `linux/packaging/deb.md`, `README.md`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`, `CHANGELOG.md`.
* **Новая платформа:** `openspec/platforms/<platform>.md`, `docs/user/<platform>/user-guide.{md,pdf}`, `docs/developer/<platform>/developer-guide.{md,pdf}`, `docs/screenshots/<platform>/`, `docs/README.md`, `README.md`.

## 3. Платформа, стек и архитектура (Linux Desktop / Flutter)

* Текущая целевая платформа: Ubuntu 22.04 / 24.04 LTS `x64` (Flutter Linux Desktop, `.deb`).
* Не добавляйте несогласованные пакеты. Запрещены `json_serializable`, `injectable`, `sqlite3_flutter_libs`.
* Сохраняйте `APPLICATION_ID = ru.itwk.desks` (`Release`), `ru.itwk.desks.dev` (`Debug`/`Profile`) и `BINARY_NAME = desks`.
* Слои DDD: `domain` (pure Dart, только `fpdart`/`freezed`) → `application` (`AuthService`, `BoardsService`, `BoardDetailService`, `BackupService`) → `infrastructure` → `presentation`.
* Импорты только `package:desks/...`; форматирование `dart format --line-length 80`; соблюдайте `very_good_analysis` + strict analyzer.
* Presentation отображает типизированные `Failure` 1-в-1 в русские строки из `openspec/specs/`; не парсит тексты исключений и не задаёт `TextField.maxLength`.
* Придерживайтесь TDD (Red → Green → Refactor) со ссылкой в `group`/`test` на `Requirement`/`Scenario` из OpenSpec.

## 4. Инварианты безопасности данных и релизов

* Никогда не удаляйте и не пересоздавайте `app.db` при повреждении или сбое миграции; перед Drift `onUpgrade` обязательны `PRAGMA quick_check` и атомарный `pre-migration-v<N>` backup без перезаписи существующей валидной копии.
* Никогда не делайте фолбэк из GNOME Keyring в открытый файл.
* `reorderLists` и `moveCard` принимают `targetIndex` и выполняют расчёт соседей/перенумерацию внутри одной SQLite-транзакции.
* Готовые `.deb`-пакеты не коммитятся в git; релизы ведутся в ветках от `main`, тегируются `v<VERSION>` и публикуются с `.sha256` и заметками из `CHANGELOG.md`.
