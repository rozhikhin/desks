# Desks (Ubuntu Desktop / Flutter)

Локальный офлайн-канбан для Ubuntu 22.04 / 24.04 LTS (x64) на Flutter с локальной базой SQLite (`drift`) и хранением сессии в GNOME Keyring (`flutter_secure_storage`).

## Документация

Продуктовые требования, границы MVP, валидация, алгоритм позиций и дословные тексты интерфейса заданы в `openspec/` (единый источник правды):

* [openspec/project.md](openspec/project.md) — устав проекта, платформа, стек, границы MVP, надёжность данных и модель угроз.
* [openspec/specs/auth/spec.md](openspec/specs/auth/spec.md) — регистрация, вход, автологин, выход, редиректы и тексты ошибок.
* [openspec/specs/kanban/ordering.md](openspec/specs/kanban/ordering.md) — расчёт `REAL`-позиций и перенумерация.
* [openspec/specs/kanban/boards.md](openspec/specs/kanban/boards.md) — доски, палитра, диалоги, удаление.
* [openspec/specs/kanban/lists.md](openspec/specs/kanban/lists.md) — колонки, перестановка, правила владения.
* [openspec/specs/kanban/cards.md](openspec/specs/kanban/cards.md) — карточки, превью описаний, перетаскивание.
* [openspec/tasks.md](openspec/tasks.md) — разбивка Этапов 0–4 на 18 атомарных задач с точными командами проверки и шпаргалкой по сложным узлам.
* [desks_flutter.md](desks_flutter.md) — архитектура (DDD), контракты слоёв, схема БД, Style Guide, стратегия TDD и поэтапный план реализации (Этапы 0–4).
* [linux/packaging/deb.md](linux/packaging/deb.md) — сборка, установка и удаление `.deb`-пакета для Ubuntu Desktop (x64). В `linux/packaging/icons/` хранятся иконки приложения (`ru.itwk.desks.svg` и `ru.itwk.desks.png`), включаемые в `.deb`-пакет.

## Системные зависимости Ubuntu

Помимо стандартного Flutter Linux desktop toolchain, для `flutter_secure_storage` требуются:

```bash
sudo apt-get install -y libsecret-1-dev libjsoncpp-dev
```

## Старт Этапа 0

Инициализация каркаса Flutter выполняется из корня репозитория (рядом с `openspec/`):

```bash
flutter create --org ru.itwk --platforms=linux --project-name desks .
```

Подробный порядок этапов и список зависимостей — в [desks_flutter.md](desks_flutter.md).

## Версионирование и релизы

* Каждая новая версия разрабатывается в отдельной ветке от `main`, проходит полное тестирование (форматирование, анализатор, unit/widget- и integration-тесты, проверку `.deb`) и только после этого вливается в `main`.
* Для каждой версии ведётся журнал изменений в `CHANGELOG.md` (версия, дата, список изменений и примечания по миграциям БД).
* Готовые `.deb`-пакеты не коммитятся в git — релизы публикуются в GitHub / GitLab Releases по git-тегу `v<VERSION>` вместе с файлом контрольных сумм `.sha256` и заметками из `CHANGELOG.md`.
* Инструкция по сборке, публикации, обновлению и откату `.deb`-пакета — в [linux/packaging/deb.md](linux/packaging/deb.md).
