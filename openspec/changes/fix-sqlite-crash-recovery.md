# Фикс crash-recovery SQLite в `DatabaseBootstrap`

После аварийного завершения процесса или при использовании WAL-журнала рядом с `app.db` могут оставаться hot `-journal` или `-shm`/`-wal` файлы. Ранее `DatabaseBootstrap` открывал существующую базу через `OpenMode.readOnly`, из-за чего `PRAGMA quick_check;` завершался ошибкой `SQLITE_READONLY_ROLLBACK` (для hot `-journal`) или `SQLITE_READONLY_RECOVERY` / `SQLITE_READONLY_CANTINIT` (для WAL/`-wal`/`-shm`), и пользователь видел ложный экран «Не удалось открыть данные».

## Контракт

* При наличии файла `app.db` bootstrap-инспекция открывает базу в `OpenMode.readWrite`, позволяя движку SQLite выполнить штатный crash-recovery (откат hot `-journal` или восстановление WAL/`-shm`) до выполнения `PRAGMA quick_check;`.
* После `PRAGMA quick_check;` соединение переводится в `PRAGMA query_only = ON;`, чтобы дальнейшее чтение метаданных (`PRAGMA user_version;`) не выполняло запись в пользовательскую базу.
* При классификации ошибок `SqliteException` разделяются:
  * ошибки доступа, блокировки и I/O (`SQLITE_PERM`, `SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_READONLY*`, `SQLITE_IOERR`, `SQLITE_CANTOPEN`) -> `DatabaseBootstrapFailure.openFailed`;
  * ошибки повреждения формата (`SQLITE_CORRUPT`, `SQLITE_NOTADB`, некорректный результат `PRAGMA quick_check` / `PRAGMA user_version`) -> `DatabaseBootstrapFailure.corruptedDatabase`.
* Ни одна ошибка bootstrap не удаляет, не пересоздаёт и не модифицирует пользовательские данные намеренно; резервная копия выполняется только после успешного `PRAGMA quick_check;`.

## Влияние на файлы и тесты

* `openspec/project.md` — уточняется инвариант шага 1 bootstrap-фазы.
* `lib/core/database/database_bootstrap.dart` — добавляется seam `DatabaseOpenAction`, открытие в `OpenMode.readWrite`, `PRAGMA query_only = ON;` после `quick_check`, классификатор ошибок и безопасное закрытие.
* `test/core/database/database_bootstrap_test.dart` — тесты hot-journal crash recovery, read-only/unwritable прав и полного покрытия веток отказов.
