# Журнал изменений

Все заметные изменения этого проекта документируются в этом файле.

Формат основан на [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/),
проект придерживается [семантического версионирования](https://semver.org/lang/ru/).

## [1.0.2] - 2026-12-12

Патч-релиз: повышение надёжности запуска, хранения секретов, управления сессией и одиночного экземпляра на Linux.

Схема БД: `schemaVersion = 1` (миграция не требуется).

### Исправлено

- **Crash-recovery SQLite при старте (`DatabaseBootstrap`):** существующая `app.db` открывается в `OpenMode.readWrite` перед `PRAGMA quick_check` (что позволяет SQLite откатить горячий `-journal` или восстановить WAL/`-shm`) и сразу переводится в `PRAGMA query_only = ON;` для чтения метаданных. Операционные ошибки и блокировки (`SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_CANTOPEN`, `SQLITE_READONLY*`, `SQLITE_PERM`, `SQLITE_IOERR`) и ошибки закрытия соединения после успешной проверки разделены с `corruptedDatabase`.
- **Изоляция секретов, обработка сбоев запуска и владение сессией:** пароль маскируется в `ValueFailure` (`failedValue: '***'`) и `toString()` состояний `LoginFormState` / `RegisterFormState`; весь запуск в `buildRootApp()` (с откатом DI при частичной инициализации) и вызовы `PasswordHasher` в `SqliteAuthRepository` защищены перехватом `on Object`; `PasswordHasher.verify` ограничивает число итераций потолком `1 000 000` до запуска изолята; `AuthService` сериализует операции с сессией и публикует broadcast-поток `sessionChanges` для `AuthBloc`, чтобы вход, выход и `registrationSessionFailure` доставлялись без гонок и двойных переходов даже после закрытия формы, а кнопки перехода на формах отключаются на время отправки.
- **Один экземпляр на Linux и изоляция `dev`/`release`:** убран `G_APPLICATION_NON_UNIQUE`, повторный запуск фокусирует существующее окно через `gtk_window_present` с учётом версии GLib, защищён разбор `argv` при `argc == 0`; Debug/Profile-сборки используют `APPLICATION_ID = ru.itwk.desks.dev` и ключ GNOME Keyring `current_user_id.dev`, не затрагивая данные установленного Release-пакета.
- **Стабильность UI и DnD:** убрана досрочная отправка форм входа/регистрации по `Enter` из полей с `TextInputAction.next`; длинные названия досок в сетке `/boards` обрезаются многоточием без переполнения; в `BoardDetailBloc` параллельные обновления `watchBoard` во время DnD больше не отбрасываются при успехе и сохраняются при откате, а устаревшие баннеры ошибок перемещения и выхода очищаются при дальнейших действиях и переходе в доску.
- **Схема БД, миграции и диагностика сбоев:** добавлены индексы таблиц `boards`/`board_lists`/`cards`, `AppDatabase.latestSchemaVersion = 1`, эталонный снимок `drift_schemas/drift_schema_v1.json` с `SchemaVerifier`-тестами и `PRAGMA busy_timeout = 5000`; `DatabaseBootstrap` отклоняет непустую БД с `user_version <= 0`, проверяет целостность `.tmp` и существующего pre-migration backup (при наличии маркера незавершённой миграции), архивирует резервную копию с UTC-меткой после успешного `SELECT 1` и выводит информативный фатальный экран с путями к БД и ротируемому логу `AppLogger` (`$XDG_STATE_HOME/<appId>/desks.log`).
- **Диалоги, безопасность и Linux/CI-инфраструктура:** операции диалогов вынесены в `DialogActionCubit` с блокировкой закрытия (`PopScope`/«Отмена») во время отправки; `BoardDetailPage` валидирует `boardId` из маршрута; `SqliteAuthRepository.login` выполняет фиктивную PBKDF2-проверку при отсутствии email; `linux/runner/my_application.cc` откладывает повторную активацию окна до `first-frame`; удалена EOL-зависимость `sqlite3_flutter_libs` и лишний `libjsoncpp-dev`; добавлены скрипт `./tool/build_deb.sh` (динамический `libc6`, `postinst`/`postrm`, `.sha256`) и `.github/workflows/ci.yml`.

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
