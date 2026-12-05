import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trello_clone/features/auth/infrastructure/session_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('openspec/project.md — Модель безопасности', () {
    test('secure storage без файлового fallback, '
        'единственный ключ current_user_id', () async {
      expect(LinuxOptions.defaultOptions.toMap(), isEmpty);

      final values = <String, String>{};
      FlutterSecureStorage.setMockInitialValues(values);
      const storage = SecureSessionStorage();

      expect(await storage.readCurrentUserId(), isNull);

      await storage.writeCurrentUserId('user-1');

      expect(values.keys, ['current_user_id']);
      expect(values['current_user_id'], 'user-1');
      expect(SecureSessionStorage.currentUserIdKey, 'current_user_id');
      expect(await storage.readCurrentUserId(), 'user-1');

      await storage.deleteCurrentUserId();

      expect(values.containsKey('current_user_id'), isFalse);
      expect(await storage.readCurrentUserId(), isNull);
    });
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Старт и автологин', () {
    test(
      'Scenario: Ключа нет — отсутствие ключа это null, не ошибка',
      () async {
        FlutterSecureStorage.setMockInitialValues(<String, String>{});
        const storage = SecureSessionStorage();

        expect(await storage.readCurrentUserId(), isNull);
      },
    );

    test('Scenario: Secure storage недоступно — '
        'ошибка чтения пробрасывается', () {
      final storage = SecureSessionStorage(storage: _FailingStorage(_Op.read));

      expect(storage.readCurrentUserId, throwsA(isA<StateError>()));
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Вход', () {
    test('Scenario: Сессию не удалось сохранить — '
        'ошибка записи пробрасывается', () {
      final storage = SecureSessionStorage(storage: _FailingStorage(_Op.write));

      expect(
        () => storage.writeCurrentUserId('user-1'),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Выход', () {
    test('Scenario: Сессию не удалось удалить — '
        'ошибка удаления пробрасывается', () {
      final storage = SecureSessionStorage(
        storage: _FailingStorage(_Op.delete),
      );

      expect(storage.deleteCurrentUserId, throwsA(isA<StateError>()));
    });
  });
}

enum _Op { read, write, delete }

final class _FailingStorage extends FlutterSecureStorage {
  new(this._op);

  final _Op _op;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    if (_op == _Op.read) {
      throw StateError('read $key');
    }
    throw StateError('unexpected read');
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    if (_op == _Op.write) {
      throw StateError('write $key');
    }
    throw StateError('unexpected write');
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    if (_op == _Op.delete) {
      throw StateError('delete $key');
    }
    throw StateError('unexpected delete');
  }
}
