# Trello Clone (Ubuntu Desktop / Flutter)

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
* [trello_flutter.md](trello_flutter.md) — архитектура (DDD), контракты слоёв, схема БД, Style Guide, стратегия TDD и поэтапный план реализации (Этапы 0–4).
* [linux/packaging/deb.md](linux/packaging/deb.md) — сборка, установка и удаление `.deb`-пакета для Ubuntu Desktop (x64).

## Системные зависимости Ubuntu

Помимо стандартного Flutter Linux desktop toolchain, для `flutter_secure_storage` требуются:

```bash
sudo apt-get install -y libsecret-1-dev libjsoncpp-dev
```

## Старт Этапа 0

Инициализация каркаса Flutter выполняется из корня репозитория (рядом с `openspec/`):

```bash
flutter create --org com.example --platforms=linux --project-name trello_clone .
```

Подробный порядок этапов и список зависимостей — в [trello_flutter.md](trello_flutter.md).
