# Журнал изменений

Все заметные изменения этого проекта документируются в этом файле.

Формат основан на [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/),
проект придерживается [семантического версионирования](https://semver.org/lang/ru/).

## [1.0.1] - 2026-12-07

Патч-релиз: собственная иконка приложения в меню Ubuntu и в окне «Доски».

База данных: схема Drift не менялась (`schemaVersion = 1`). Миграция не требуется.

### Добавлено

- Векторная (`SVG`) и растровая (`256×256 PNG`) иконки `ru.itwk.desks`
  в `linux/packaging/icons/`. Пакет `.deb` устанавливает их в тему `hicolor`:
  `/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg` и
  `/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png`.
  Ярлык содержит `Icon=ru.itwk.desks`. Linux-раннер вызывает
  `gtk_window_set_icon_name(window, APPLICATION_ID)`.
  Документация сборки `.deb` обновлена.

## [1.0.0] - 2026-12-07

Первый релиз локального офлайн-канбана Desks для Ubuntu Desktop (x64).

База данных: начальная схема Drift `schemaVersion = 1`. Миграции с предыдущих
версий нет — это первая выпущенная схема.

### Добавлено

- Локальные учётные записи: регистрация, вход, автологин и выход.
  Пароли хешируются PBKDF2-HMAC-SHA256 (100 000 итераций) вне главного
  изолята через `Isolate.run`. Идентификатор сессии `current_user_id`
  хранится в GNOME Keyring (`flutter_secure_storage`) без фолбэка
  в открытый файл.
- Канбан-доски, колонки и карточки: полный CRUD, палитра из 8 цветов,
  превью описаний, перестановка колонок и перетаскивание карточек (DnD)
  с автопрокруткой. Позиции `REAL` и перенумерация считаются внутри одной
  транзакции SQLite.
- Надёжность данных: SQLite (Drift, `schemaVersion = 1`),
  `PRAGMA foreign_keys = ON`. До монтирования GoRouter выполняется
  `DatabaseBootstrap`: `PRAGMA quick_check` и атомарный pre-migration
  backup через SQLite backup API. При ошибке проверки, копирования или
  миграции `app.db` не удаляется и не перезаписывается.
- Полная русская локализация интерфейса (`Locale('ru')`) и десктопный UX:
  `Enter` и `Escape` в диалогах, блокировка кнопок на время async-операций,
  явные `Scrollbar`.
- Упаковка для Ubuntu Desktop (x64) в пакет `desks`
  (`APPLICATION_ID = ru.itwk.desks`, `BINARY_NAME = desks`):
  `/opt/desks/`, `/usr/bin/desks`,
  `/usr/share/applications/ru.itwk.desks.desktop`.
