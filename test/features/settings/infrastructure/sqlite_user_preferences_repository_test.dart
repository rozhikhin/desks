import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:desks/features/settings/infrastructure/sqlite_user_preferences_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const _user1 = UniqueId.fromTrustedString(
  '11111111-1111-4111-8111-111111111111',
);
const _user2 = UniqueId.fromTrustedString(
  '22222222-2222-4222-8222-222222222222',
);

void main() {
  group(
    'openspec/specs/settings/spec.md — SqliteUserPreferencesRepository',
    () {
      late AppDatabase database;
      late SqliteUserPreferencesRepository repository;

      setUp(() async {
        database = AppDatabase(NativeDatabase.memory());
        repository = SqliteUserPreferencesRepository(
          settingsDao: database.settingsDao,
        );
        await database.customStatement(
          'INSERT INTO users (id, email, password_hash, created_at) '
          "VALUES ('${_user1.getOrCrash()}', 'u1@example.com', 'hash', 1), "
          "('${_user2.getOrCrash()}', 'u2@example.com', 'hash', 2)",
        );
      });

      tearDown(() async {
        await database.close();
      });

      test('Scenario: Настройка «Формировать список Сегодня» по умолчанию '
          'выключена — returns defaults when no row exists', () async {
        expect(
          await repository.load(_user1),
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences.defaults,
          ),
        );
        expect(
          await repository.watch(_user1).first,
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences.defaults,
          ),
        );
      });

      test('Scenario: Независимое включение и сохранение — watch reacts to '
          'setShowTodayBoard and isolates users', () async {
        final events = <Either<SettingsFailure, UserPreferences>>[];
        final sub = repository.watch(_user1).listen(events.add);
        addTearDown(sub.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(events, [
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences.defaults,
          ),
        ]);

        expect(
          await repository.setShowTodayBoard(userId: _user1, enabled: true),
          const Right<SettingsFailure, Unit>(unit),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(
          events.last,
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences(showTodayBoard: true),
          ),
        );

        expect(
          await repository.load(_user1),
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences(showTodayBoard: true),
          ),
        );
        expect(
          await repository.load(_user2),
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences.defaults,
          ),
        );

        expect(
          await repository.setShowTodayBoard(userId: _user1, enabled: false),
          const Right<SettingsFailure, Unit>(unit),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(
          events.last,
          const Right<SettingsFailure, UserPreferences>(
            UserPreferences.defaults,
          ),
        );
      });

      test('returns SettingsFailure.databaseFailure on DB failure', () async {
        await database.customSelect('SELECT 1').get();
        await database.close();

        expect(
          await repository.load(_user1),
          const Left<SettingsFailure, UserPreferences>(
            SettingsFailure.databaseFailure(),
          ),
        );
        expect(
          await repository.setShowTodayBoard(userId: _user1, enabled: true),
          const Left<SettingsFailure, Unit>(SettingsFailure.databaseFailure()),
        );
        expect(
          await repository.watch(_user1).first,
          const Left<SettingsFailure, UserPreferences>(
            SettingsFailure.databaseFailure(),
          ),
        );
      });
    },
  );
}
