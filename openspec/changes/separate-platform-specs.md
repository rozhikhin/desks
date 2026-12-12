# Разделение OpenSpec на продуктовое ядро, фикстуры и профили платформ

Реструктуризация документации переводит `openspec/` в трёхслойную модель, позволяющую воспроизвести продукт как на текущем клиенте (Ubuntu Desktop / Flutter), так и на веб-стеке (PHP Symfony) без потери контрактов и трассируемости существующих тестов.

## Что изменено

1. **Слой 1 — Продуктовое и доменное ядро (`openspec/project.md`, `openspec/specs/`):**
   * `openspec/project.md` очищен от деталей Flutter/Linux/Drift/GNOME Keyring и сфокусирован на продуктовых границах MVP, инвариантах надёжности и правилах переносимости (включая оговорку по UTF-16 `String.length` vs Unicode code points `mb_strlen`).
   * В `openspec/specs/auth/spec.md` и `openspec/specs/kanban/{boards,lists,cards,ordering}.md` формулировки очищены от привязки к виджетам и библиотекам (`AlertDialog`, `AppBar`, `Scrollbar`, `Draggable`, `BoardDetailBloc`, `AuthBloc`, `SQLite`) при **100% сохранении** всех имён `Requirement:` и `Scenario:` для трассировки тестов.
2. **Слой 2 — Переносимые контракты и тест-векторы:**
   * [openspec/specs/use_cases.md](../specs/use_cases.md) — контракты всех 17 команд/запросов приложения, порядок валидации, транзакционные границы и соответствие ошибок HTTP-статусам.
   * [openspec/specs/data_model.md](../specs/data_model.md) — ER-диаграмма, портативный SQL-контракт и сравнение диалектов SQLite / PostgreSQL / MySQL.
   * `openspec/fixtures/validation_vectors.json` и `openspec/fixtures/ordering_vectors.json` — кросс-стековые тест-векторы, проверяемые тестом [test/core/openspec_fixtures_test.dart](../../test/core/openspec_fixtures_test.dart).
3. **Слой 3 — Профили платформ (`openspec/platforms/`):**
   * [openspec/platforms/linux_flutter.md](../platforms/linux_flutter.md) — все технические решения десктопной поставки на Flutter Linux, SQLite, GNOME Keyring, `.deb` и CI.
   * [openspec/platforms/web_symfony.md](../platforms/web_symfony.md) — целевая архитектура веб-версии на PHP Symfony (Doctrine, PostgreSQL/MySQL, HTTP-сессии, CSRF, `Voter`ы, `FOR UPDATE`, Turbo/API и PHPUnit conformance-тесты).

Поведение существующего приложения на Flutter Linux при этом не меняется.
