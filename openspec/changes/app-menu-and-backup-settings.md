# Главное меню, экран настроек и резервное копирование БД

Это предложение расширяет контракт Desks за пределы MVP, добавляя единое меню приложения («Настройки», «Документация», «О программе»), защищённый экран настроек `/settings` и подсистему ручного и стартового резервного копирования базы данных SQLite с автоматической очисткой устаревших копий по сроку хранения.

## Мотивация

* Пользователю нужен быстрый доступ из интерфейса к версии установленной программы, актуальной пользовательской Markdown-документации на GitHub и экрану настроек.
* Локальная база данных `app.db` является единственным критичным файлом пользовательских данных; встроенное резервное копирование через SQLite Online Backup API с ротацией по сроку хранения снижает риск потери данных без ручного копирования файлов.

## Изменения контракта

1. **Главное меню приложения (`openspec/specs/settings/spec.md`):**
   * На авторизованных экранах (`/boards`, `/boards/:boardId`) в `AppBar` добавляется меню с пунктами «Настройки», «Документация» и «О программе».
   * На гостевых экранах (`/login`, `/register`) доступно сокращённое меню («Документация», «О программе») без пункта «Настройки».
   * Пункт «О программе» открывает диалог с названием `Desks («Доски»)` и актуальной версией программы (из `pubspec.yaml`, начиная с `1.1.0`).
   * Пункт «Документация» открывает в системном браузере `https://github.com/rozhikhin/desks/blob/main/docs/user/linux-deb/user-guide.md`. При сбое запуска браузера показывается диалог с понятным текстом и выделяемым URL.
2. **Маршрутизация (`openspec/specs/auth/spec.md`):**
   * Добавлен защищённый маршрут `/settings` (доступен только при `AuthAuthenticated`; при `unauthenticated` редирект на `/login`, при `unknown` — на `/splash`).
3. **Схема базы данных (`openspec/specs/data_model.md`, `schemaVersion: 1 → 2`):**
   * Добавлена синглтон-таблица `backup_settings` (`id = 1`, `is_enabled`, `directory_path`, `backup_on_startup`, `retention_days`).
   * Значения по умолчанию: `is_enabled = 0`, `directory_path = ''`, `backup_on_startup = 0` (режим «вручную»), `retention_days = 30`.
   * Переход `v1 → v2` выполняется транзакционно в `AppDatabase.onUpgrade` после обязательного `PRAGMA quick_check` и атомарного pre-migration backup (`app.db.pre-migration-v1`) в `DatabaseBootstrap`.
4. **Аудит критичных файлов и механизм резервного копирования:**
   * Единственный критичный файл данных — `app.db` (содержит учётные записи, доски, колонки, карточки и настройки). Сессия GNOME Keyring (`current_user_id` / `.dev`) намеренно **не** выгружается в файл (инвариант безопасности); диагностические логи `desks.log*` и служебные `pre-migration-v*` не копируются.
   * Главный переключатель «Выполнять резервное копирование»: если снят, остальные поля раздела и кнопка ручного копирования недоступны для редактирования/нажатия, ранее сохранённые значения сохраняются в БД, а резервное копирование (ни ручное, ни при старте) не выполняется.
   * Строгое разделение сохранения и запуска: кнопка «Создать резервную копию сейчас» использует только сохранённые в БД настройки и недоступна при наличии несохранённых изменений в форме (отображается подсказка «Сохраните изменения настроек перед ручным копированием»).
   * Резервное копирование выполняется вне UI-изолята (`Isolate.run`) через SQLite Online Backup API с открытием `app.db` в `OpenMode.readOnly`, `PRAGMA busy_timeout = 5000`, проверкой `.tmp` через `PRAGMA quick_check == 'ok'`, ограничением прав доступа (`chmod 0600` на временный файл копии до переименования и `chmod 0700` только на вновь созданный каталог; на non-POSIX ФС ошибка `chmod` логируется как предупреждение и не прерывает бэкап) и атомарным `rename` в `<prefix>-YYYYMMDDTHHMMSSZ.db` (`desks-backup` в Release, `desks-dev-backup` в Debug/Profile).
   * Удаление устаревших копий (старше `retention_days` суток по UTC-метке имени файла) выполняется **строго после** успешного создания и проверки новой копии — как при ручном копировании, так и при автоматическом запуске после старта приложения. Сторонние файлы в каталоге и свежая копия не затрагиваются.
5. **Нативная интеграция Linux (`openspec/platforms/linux_flutter.md`):**
   * Без добавления внешних пакетов в `pubspec.yaml` добавлен GTK3 `FlMethodChannel` (`ru.itwk.desks/desktop`) для `openUrl` (`gtk_show_uri_on_window`, только `https://`) и `pickDirectory` (`GtkFileChooserNative`, `GTK_FILE_CHOOSER_ACTION_SELECT_FOLDER`).

## Влияние на файлы и документацию

* `openspec/specs/settings/spec.md`, `openspec/specs/auth/spec.md`, `openspec/specs/data_model.md`, `openspec/specs/use_cases.md`, `openspec/platforms/linux_flutter.md`, `openspec/project.md`, `openspec/roadmap.md`, `openspec/tasks.md`.
* `pubspec.yaml` (`1.1.0+4`), `drift_schemas/drift_schema_v2.json`.
* `lib/core/{config,platform,database,di,router}/`, `lib/features/settings/`, `lib/features/{auth,kanban}/presentation/pages/`, `lib/app.dart`, `lib/main.dart`, `linux/runner/`.
* `desks_flutter.md`, `CHANGELOG.md`, `README.md`, `linux/packaging/deb.md`, `docs/README.md`, `docs/user/linux-deb/user-guide.{md,pdf}`, `docs/developer/linux-deb/developer-guide.{md,pdf}`, `tool/generate_diagrams.py`, `tool/capture_screenshots_test.dart`.
