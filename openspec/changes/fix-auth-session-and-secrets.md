# Изоляция секретов, обработка ошибок запуска/Isolate и владение сессией в `AuthService`

Релизная сборка вскрыла четыре риска надёжности и безопасности в контуре запуска и аутентификации:
1. Пароли могли попадать в строки диагностики (`ValueFailure` при ошибках длины `Password`, стандартный `toString()` у `LoginFormState` и `RegisterFormState`).
2. `main.dart` выполнял `getApplicationSupportDirectory()` и `DatabaseBootstrap().prepare()` вне `try`, а при ошибке открытия Drift-базы ловил только `Exception` (исключая `Error`), что вело к необработанному исключению на старте вместо показа `DatabaseFatalErrorApp`.
3. `SqliteAuthRepository` вызывал `PasswordHasher.hashPassword` и `verify` вне `try`, из-за чего `IsolateSpawnException` или `Error` изолята падали необработанным исключением вместо возврата `AuthFailure.databaseFailure`.
4. `AuthBloc` и `AuthService` могли расходиться по состоянию сессии (`registrationSessionFailed`, параллельные `login`/`register`/`logout` без сериализации), а кнопки перехода на экране входа/регистрации оставались активными во время отправки.

## Контракт

* `Password` всегда передаёт `failedValue: '***'` в `ValueFailure.tooShort` / `ValueFailure.exceedingLength`.
* `LoginFormState` и `RegisterFormState` переопределяют `toString()`, скрывая поля паролей (включая `confirmPassword`) под `'***'`.
* Логика инициализации приложения вынесена в проверяемую функцию `buildRootApp(...)`, где весь путь (`getApplicationSupportDirectory`, `DatabaseBootstrap().prepare`, `AppDatabase`, `SELECT 1`) обёрнут в `try ... on Object`, и любой сбой возвращает `DatabaseFatalErrorApp`.
* `PasswordHasher` принимает инъекцию `IsolateRunner` для детерминированного тестирования сбоев изолята (`const`-совместимый) и ограничивает число итераций при проверке потолком `maxVerifyIterations = 1 000 000` (отклоняя аномальные значения без запуска изолята), а `SqliteAuthRepository.register`/`login` оборачивают вызов hasher и БД в `try / on Object` с возвратом `AuthFailure.databaseFailure()`.
* `AuthService` сериализует все операции с сессией (`getCurrentUser`, `register`, `login`, `logout`) и публикует broadcast-поток `Stream<SessionChange>` (`SessionAuthenticated(user)`, `SessionUnauthenticated()`, `SessionRegistrationPersistenceFailed()`).
* `AuthBloc` подписывается на `AuthService.sessionChanges` в конструкторе, отменяет подписку в `close()`, переводит состояние в `unauthenticated` при успешном `logout` исключительно через `SessionUnauthenticated` (без двойной эмиссии и без перезаписи более новой сессии при ошибке), и игнорирует поздний ответ `AuthStarted`, если состояние уже вышло из `AuthUnknown`.
* На `LoginPage` и `RegisterPage` кнопки «Создать аккаунт» и «Уже есть аккаунт» неактивны (`onPressed: null`), пока `state.isSubmitting == true`. При `AuthRegistrationSessionFailed` пользователь перенаправляется на `/login` с отображением сообщения о сбое сохранения сессии.

## Влияние на файлы и тесты

* `lib/features/auth/domain/password.dart`, `lib/features/auth/presentation/cubit/login_form_cubit.dart`, `lib/features/auth/presentation/cubit/register_form_cubit.dart`
* `lib/main.dart`, `lib/features/auth/infrastructure/password_hasher.dart`, `lib/features/auth/infrastructure/sqlite_auth_repository.dart`
* `lib/features/auth/application/auth_service.dart`, `lib/features/auth/presentation/bloc/auth_event.dart`, `lib/features/auth/presentation/bloc/auth_bloc.dart`
* `lib/features/auth/presentation/pages/login_page.dart`, `lib/features/auth/presentation/pages/register_page.dart`, `lib/core/di/injection.dart`
* `test/features/auth/**`, `test/core/database/startup_test.dart`, а также mock `AuthService` в тестах `app_router_test.dart`, `boards_page_test.dart`, `board_detail_page_test.dart`.
