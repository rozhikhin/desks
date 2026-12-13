import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/i_user_preferences_repository.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

final class _MockUserPreferencesRepository extends Mock
    implements IUserPreferencesRepository;

const _userId = UniqueId.fromTrustedString(
  '11111111-1111-4111-8111-111111111111',
);

void main() {
  group('openspec/specs/use_cases.md — UserPreferencesService', () {
    late _MockUserPreferencesRepository repository;
    late UserPreferencesService service;

    setUp(() {
      repository = _MockUserPreferencesRepository();
      service = UserPreferencesService(repository);
    });

    test(
      'delegates watchPreferences, loadPreferences, and setShowTodayBoard',
      () async {
        const prefs = UserPreferences(showTodayBoard: true);
        when(() => repository.watch(_userId))
            .thenAnswer((_) => Stream.value(const Right(prefs)));
        when(() => repository.load(_userId))
            .thenAnswer((_) async => const Right(prefs));
        when(
          () => repository.setShowTodayBoard(userId: _userId, enabled: false),
        ).thenAnswer((_) async => const Right(unit));

        expect(
          await service.watchPreferences(_userId).first,
          const Right<SettingsFailure, UserPreferences>(prefs),
        );
        expect(
          await service.loadPreferences(_userId),
          const Right<SettingsFailure, UserPreferences>(prefs),
        );
        expect(
          await service.setShowTodayBoard(userId: _userId, enabled: false),
          const Right<SettingsFailure, Unit>(unit),
        );
      },
    );
  });
}
