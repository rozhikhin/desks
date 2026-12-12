# Режим одного экземпляра на Linux и разделение Debug/Profile от Release

Ранее Linux-раннер регистрировал `GtkApplication` с флагом `G_APPLICATION_NON_UNIQUE`, позволяя одновременно запускать несколько процессов поверх одного каталога данных и GNOME Keyring, а все типы сборки использовали один `APPLICATION_ID = ru.itwk.desks` и один ключ `current_user_id`.

## Контракт

* На пользовательской D-Bus session работает только один экземпляр процесса приложения и одно `GtkWindow`:
  * Флаг запуска выбирается по версии GLib (`#if GLIB_CHECK_VERSION(2, 74, 0)` -> `G_APPLICATION_DEFAULT_FLAGS`, иначе `G_APPLICATION_FLAGS_NONE`) без `G_APPLICATION_NON_UNIQUE`.
  * Повторный запуск активирует первый экземпляр: при наличии существующего окна в `my_application_activate` оно показывается (если скрыто) и выводится на передний план через `gtk_window_present(...)` без создания второго `FlView`, а второй процесс завершается с кодом `0`.
* Идентификаторы и хранилище разделены по режиму сборки:
  * **Release** (`CMAKE_BUILD_TYPE = Release` / `kReleaseMode == true`): `APPLICATION_ID = ru.itwk.desks`, каталог данных `~/.local/share/ru.itwk.desks`, ключ Keyring `current_user_id`.
  * **Debug / Profile** (`kReleaseMode == false`): `APPLICATION_ID = ru.itwk.desks.dev`, каталог данных `~/.local/share/ru.itwk.desks.dev`, ключ Keyring `current_user_id.dev`.

## Влияние на файлы и тесты

* `linux/runner/my_application.cc`, `linux/CMakeLists.txt`
* `lib/features/auth/infrastructure/session_storage.dart`
* `openspec/project.md`, `.cursor/rules/project.mdc`, `desks_flutter.md`
* `test/features/auth/infrastructure/session_storage_test.dart`, проверка сборки `flutter build linux --debug` и `--release`, а также `dbus-run-session -- flutter test -d linux integration_test/`.
