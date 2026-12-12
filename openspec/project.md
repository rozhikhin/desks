# Desks

Локальный канбан для Ubuntu Desktop. Один пользователь на этой машине работает со своими досками. Сеть, синхронизация и совместный доступ в эту версию не входят.

## Платформа

* Ubuntu 22.04 и 24.04 LTS, x64, Flutter Linux desktop.
* Android, iOS и Web не собираются и не описываются в спецификациях.
* Имя пакета Dart: `desks`.
* Организация: `ru.itwk`.
* Linux-идентификаторы: `APPLICATION_ID = ru.itwk.desks` для `Release` (`ru.itwk.desks.dev` для `Debug` и `Profile` — валидный rDNS с точкой, обязателен для `GtkApplication` / `g_application_id_is_valid`; используется `path_provider_linux` для каталога данных `~/.local/share/ru.itwk.desks` или `~/.local/share/ru.itwk.desks.dev`), `BINARY_NAME = desks` (имя исполняемого файла). Ключ сессии Keyring изолирован аналогично: `current_user_id` в Release и `current_user_id.dev` в Debug/Profile.
* Один процесс на пользовательском D-Bus session и одно `GtkWindow`: повторный запуск фокусирует/показывает существующее окно через `gtk_window_present` и завершается с кодом `0`. Заголовок окна: «Доски».
* Поставка в формате `.deb`: пакет `desks` (`amd64`), пути установки `/opt/desks/`, `/usr/bin/desks`, `/usr/share/applications/ru.itwk.desks.desktop` (`StartupWMClass=ru.itwk.desks`), `/usr/share/icons/hicolor/scalable/apps/ru.itwk.desks.svg` и `/usr/share/icons/hicolor/256x256/apps/ru.itwk.desks.png` (`Icon=ru.itwk.desks`). Установка, обновление и удаление пакета не затрагивают пользовательские данные (`~/.local/share/ru.itwk.desks/app.db` и GNOME Keyring). Инструкция сборки — в `linux/packaging/deb.md`.

## Стек

* Flutter stable (`>=3.50.0 <4.0.0`), Dart 3, null safety.
* `flutter_bloc` + `bloc_concurrency` (`sequential()` для последовательной обработки перемещений в `BoardDetailBloc`) — единственный способ хранить UI-состояние.
* `flutter_localizations` (SDK) с `Locale('ru')` и делегатами локализации Material/Widgets/Cupertino в `MaterialApp.router`, чтобы системные контекстные меню и тултипы были на русском.
* `drift` (вместе с нативным `libsqlite3.so`, поставляемым `sqlite3` через Native Assets hook Flutter).
* `path_provider`: файл базы `<applicationSupportDirectory>/app.db`, ротируемый лог ошибок `$XDG_STATE_HOME/<appId>/desks.log` (по умолчанию `~/.local/state/ru.itwk.desks/desks.log` в `Release` и `~/.local/state/ru.itwk.desks.dev/desks.log` в `Debug`/`Profile`).
* На стандартном XDG каталог приложения — `~/.local/share/ru.itwk.desks` в `Release` и `~/.local/share/ru.itwk.desks.dev` в `Debug`/`Profile` (подтверждено для `path_provider_linux` 2.2.2 по `APPLICATION_ID`).
* `flutter_secure_storage` через libsecret / GNOME Keyring.
* `cryptography` для PBKDF2-HMAC-SHA256; вычисление и проверка хеша выносятся вне главного UI-изолята через `Isolate.run(...)`.
* `go_router`, `fpdart`, `freezed`, `get_it`, `uuid`.
* `json_serializable` и `injectable` не подключаются: зависимости регистрируются вручную через `get_it`.

Сборка на Ubuntu требует `libsecret-1-dev` (для упаковки `.deb` также `binutils` и `dpkg`).

## Границы MVP

В карточке есть название, описание, позиция и время создания. Меток, сроков, чеклистов, участников, комментариев и вложений нет.

Удаление доски, колонки и карточки физическое. Корзины, архива и отмены действия нет.

Нет восстановления пароля, смены пароля, удаления профиля и переключения между аккаунтами в одном сеансе. Чтобы войти другим человеком, текущий пользователь нажимает «Выйти».

Доска видна только владельцу (`owner_id`).

## Данные и валидация

* Идентификаторы создаёт клиент: UUID v4, строка.
* `created_at` — Unix-время в миллисекундах, UTC, колонка `INTEGER`.
* Позиции колонок и карточек — строго положительные конечные `REAL` (`position > 0`). Алгоритм записан в `specs/kanban/ordering.md`.
* Пароль в базе хранится одной строкой `pbkdf2_sha256$100000$<salt_base64>$<hash_base64>`. Отдельной колонки соли нет.
* Единая мера длины строк во всех спецификациях — `String.length` (UTF-16 code units) в домене. В UI-полях (`TextField`) не задаётся `maxLength`, чтобы ввод не обрезался молча и пользователь получал явную доменную ошибку валидации.

## Надёжность данных

* Актуальная `schemaVersion` базы определяется в одном месте — `AppDatabase.latestSchemaVersion` (начальная версия — `1`). Каждое следующее изменение схемы выполняется явной транзакционной миграцией и сверяется с эталоном `drift_schemas/` тестами `SchemaVerifier`; автоматическое удаление или пересоздание пользовательской базы запрещено.
* До монтирования `GoRouter` выполняется явная bootstrap-фаза `AppDatabase`:
  1. Проверка целостности существующего файла базы: файл открывается в режиме `readWrite`, чтобы движок SQLite смог выполнить штатный crash-recovery (hot `-journal` или WAL/`-wal`/`-shm`), сразу выполняется `PRAGMA quick_check` (чтобы повреждённый файл обнаруживался на старте, а не лениво на первом запросе), затем соединение переводится в `PRAGMA query_only = ON` для чтения метаданных.
  2. Чтение `PRAGMA user_version` до запуска транзакции Drift `onUpgrade`. Для непустой существующей БД `user_version <= 0` отклоняется как `corruptedDatabase`.
  3. Если `0 < user_version < targetSchemaVersion`, до начала миграции создаётся резервная копия `app.db.pre-migration-v<user_version>` через SQLite backup API во временный файл `.tmp`, с проверкой целостности `quick_check` и `user_version` до атомарного переименования. Если валидный файл `app.db.pre-migration-v<user_version>` уже существует при активном маркере `app.db.migration-in-progress-v<from>-to-v<to>`, он сохраняется без перезаписи; до запуска Drift `onUpgrade` записывается маркер незавершённой миграции. При сбое копирования `.tmp` удаляется, миграция не запускается, исходная база не меняется.
  4. Открытие Drift `AppDatabase` с `PRAGMA foreign_keys = ON` и `PRAGMA busy_timeout = 5000`, выполнение транзакционной миграции `onUpgrade` и контрольного запроса `SELECT 1`. После успеха `DatabaseBootstrap.markMigrationSucceeded(...)` архивирует backup с UTC-меткой времени и удаляет маркер.
* Runner bootstrap/миграций принимает целевую версию, часы и шаг миграции через инъекцию, чтобы файловые тесты проверяли миграции со всех выпущенных версий и откаты при сбое backup уже на стартовой `schemaVersion = 1`.
* Любая ошибка открытия/блокировки (`openFailed`: `SQLITE_PERM`, `SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_READONLY*`, `SQLITE_IOERR`, `SQLITE_CANTOPEN`), повреждения (`corruptedDatabase`: `SQLITE_CORRUPT`, `SQLITE_NOTADB`, провал `PRAGMA quick_check` или некорректный `PRAGMA user_version`), резервного копирования (`backupFailed`) или миграции (`migrationFailed` / `unsupportedSchemaVersion`) логируется через `AppLogger` и не приводит к перезаписи `app.db`. Приложение не монтирует `GoRouter`, показывает информативный фатальный экран «Не удалось открыть данные» (с причиной сбоя, путём к `app.db` и лог-файлу и подтверждением, что файл базы не изменён) и не запускает обычные сценарии.
* Резервная копия перед миграцией не заменяет полноценный экспорт; ручной экспорт и восстановление не входят в MVP.

## Модель безопасности

Локальные учётные записи разделяют профили пользователей одной установки, но не защищают данные от человека, который может читать файлы этого пользователя ОС или работать в его разблокированном сеансе. Содержимое досок в `app.db` не шифруется.

Secure storage используется только для идентификатора сохранённой сессии. Недоступность GNOME Keyring не приводит к записи идентификатора в обычный файл или другое незащищённое хранилище. Поведение при сбоях чтения, записи и удаления ключа задано в `specs/auth/spec.md`.

## Язык и десктопный UX

Интерфейс русский (включая системные виджеты Material через `flutter_localizations` и `Locale('ru')`). Доменные ошибки — типизированные значения. Русский текст появляется только в presentation-слое, строки заданы в спецификациях фич.

Для десктопного управления: во время асинхронной отправки формы или диалога кнопка подтверждения блокируется и показывает индикатор прогресса (повторные клики и `Enter` игнорируются), а в диалогах на время отправки блокируются также `Escape` и «Отмена»; вне активной отправки `Escape` закрывает диалоги без сохранения; `Enter` отправляет однострочные диалоги; списки колонок и карточек используют явные `Scrollbar` без конфликта с `Draggable`.

## Спецификации

* `specs/auth/spec.md` — регистрация, вход, сессия, выход.
* `specs/kanban/ordering.md` — позиции и перенумерация.
* `specs/kanban/boards.md` — доски.
* `specs/kanban/lists.md` — колонки.
* `specs/kanban/cards.md` — карточки и перетаскивание.
* `tasks.md` — разбивка Этапов 0–4 и последующих задач (`T-01…T-21`) с командами проверки.
