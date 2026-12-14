# Desks (Ubuntu Desktop / Flutter)

Локальный офлайн-канбан для Ubuntu 22.04 / 24.04 LTS (x64) на Flutter с локальной базой SQLite (`drift`), хранением сессии в GNOME Keyring (`flutter_secure_storage`) и встроенным офлайн-шрифтом **Golos Text** (кириллица и латиница).

## Документация

### Руководства для пользователя и разработчика (`.md` и `.pdf`)

Документация структурирована по платформам в [docs/README.md](docs/README.md) и поддерживается одновременно в **Markdown** и **PDF**:

| Платформа | Руководство пользователя (со скриншотами) | Руководство разработчика |
| --- | --- | --- |
| **Linux — `.deb`** (Ubuntu 22.04 / 24.04 LTS, `x64`) | [Markdown](docs/user/linux-deb/user-guide.md) / [PDF](docs/user/linux-deb/user-guide.pdf) | [Markdown](docs/developer/linux-deb/developer-guide.md) / [PDF](docs/developer/linux-deb/developer-guide.pdf) |

Пересборка диаграмм и PDF (и при необходимости скриншотов UI):

```bash
./tool/build_docs.sh                     # диаграммы + .pdf из .md
./tool/build_docs.sh --with-screenshots  # также перегенерировать скриншоты UI
```

> **Для разработчиков и ИИ-агентов:** при внесении изменений в проект обязательно обновляйте **все затронутые типы документации** (`openspec/`, `CHANGELOG.md`, `README.md`, руководства пользователя и разработчика в `.md` и `.pdf`, скриншоты и диаграммы). Подробные правила зафиксированы в [AGENTS.md](AGENTS.md), [CLAUDE.md](CLAUDE.md) и [.cursor/rules/project.mdc](.cursor/rules/project.mdc).

### Спецификации и архитектура (SSOT)

Продуктовые требования, границы MVP, контракты операций, схема данных, фикстуры и профили платформ заданы в `openspec/` (единый источник правды):

* [openspec/project.md](openspec/project.md) — продуктовый устав, границы MVP, структура 3-слойной спецификации и правила переносимости.
* [openspec/specs/auth/spec.md](openspec/specs/auth/spec.md) — регистрация, вход, автологин, выход, редиректы и тексты ошибок.
* [openspec/specs/kanban/ordering.md](openspec/specs/kanban/ordering.md) — расчёт `REAL`-позиций и перенумерация (доски, колонки, карточки, пункты чек-листа).
* [openspec/specs/kanban/boards.md](openspec/specs/kanban/boards.md) — доски, палитра, перетаскивание на `/boards`, виртуальная доска «Сегодня», диалоги, удаление.
* [openspec/specs/kanban/lists.md](openspec/specs/kanban/lists.md) — колонки, перестановка, правила владения.
* [openspec/specs/kanban/cards.md](openspec/specs/kanban/cards.md) — карточки, превью описаний, вложенные чек-листы подзадач (включая создание с чек-листом и DnD-перестановку пунктов), прогресс, перетаскивание, перенос между досками и копирование.
* [openspec/specs/settings/spec.md](openspec/specs/settings/spec.md) — главное меню, «О программе», ссылка на документацию, экран `/settings` (настройка рабочего пространства «Сегодня», резервное копирование БД и восстановление БД из резервной копии).
* [openspec/specs/use_cases.md](openspec/specs/use_cases.md) — платформо-независимые контракты команд и запросов, каталог ошибок и HTTP-статусы.
* [openspec/specs/data_model.md](openspec/specs/data_model.md) — ER-диаграмма (`schemaVersion = 6`), портативный SQL-контракт и сравнение SQLite / PostgreSQL / MySQL.
* [openspec/fixtures/](openspec/fixtures/) — кросс-стековые JSON-фикстуры для валидации и `ordering`.
* [openspec/platforms/linux_flutter.md](openspec/platforms/linux_flutter.md) — профиль текущей десктопной платформы (Ubuntu / Flutter / SQLite / GNOME Keyring).
* [openspec/platforms/web_symfony.md](openspec/platforms/web_symfony.md) — профиль целевой веб-платформы (PHP Symfony / Doctrine / PostgreSQL / Turbo).
* [openspec/tasks.md](openspec/tasks.md) — разбивка Этапов 0–11 (`T-01…T-59`) с командами проверки и шпаргалкой по сложным узлам.
* [openspec/changes/](openspec/changes/) — зафиксированные изменения контрактов (change proposals).
* [openspec/roadmap.md](openspec/roadmap.md) — запланированные Post-MVP инициативы (не действующий контракт).
* [desks_flutter.md](desks_flutter.md) — архитектура (DDD), контракты слоёв, схема БД, Style Guide, стратегия TDD и поэтапный план реализации (Этапы 0–4).
* [CHANGELOG.md](CHANGELOG.md) — журнал изменений по версиям (включая заметки о `schemaVersion` БД).
* [linux/packaging/deb.md](linux/packaging/deb.md) — сборка, установка и удаление `.deb`-пакета для Ubuntu Desktop (x64). В `linux/packaging/icons/` хранятся иконки приложения (`ru.itwk.desks.svg` и `ru.itwk.desks.png`), включаемые в `.deb`-пакет.

## Системные зависимости Ubuntu

Помимо стандартного Flutter Linux desktop toolchain, для `flutter_secure_storage`, D-Bus single-instance и сборки `.deb` требуются:

```bash
sudo apt-get install -y binutils dpkg libsecret-1-dev dbus-x11
```

## Разработка и проверка

`Debug`- и `Profile`-сборки используют изолированные `APPLICATION_ID = ru.itwk.desks.dev`, каталог `~/.local/share/ru.itwk.desks.dev` и ключ GNOME Keyring `current_user_id.dev`, не затрагивая данные установленного `Release`-пакета (`ru.itwk.desks`).

```bash
flutter pub get
flutter run -d linux
```

Полная проверка перед слиянием в `main`:

```bash
dart format --output=none --set-exit-if-changed --line-length 80 lib test integration_test tool
dart analyze
flutter test --coverage
dbus-run-session -- flutter test -d linux integration_test/
./tool/build_deb.sh
```

Те же проверки автоматически выполняются в `.github/workflows/ci.yml`.

После изменений в `@freezed` или Drift-таблицах перегенерируйте код:

```bash
dart run build_runner build
```

## Версионирование и релизы

* Каждая новая версия разрабатывается в отдельной ветке от `main`, проходит полное тестирование (форматирование, анализатор, unit/widget- и integration-тесты, проверку `.deb`) и только после этого вливается в `main`.
* Для каждой версии ведётся журнал изменений в `CHANGELOG.md` (версия, дата, список изменений и примечания по миграциям БД).
* Готовые `.deb`-пакеты не коммитятся в git — релизы публикуются в GitHub / GitLab Releases по git-тегу `v<VERSION>` вместе с файлом контрольных сумм `.sha256` и заметками из `CHANGELOG.md`.
* Инструкция по сборке, публикации, обновлению и откату `.deb`-пакета — в [linux/packaging/deb.md](linux/packaging/deb.md).
