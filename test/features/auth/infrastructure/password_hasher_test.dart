import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';
import 'package:desks/features/auth/infrastructure/password_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const hasher = PasswordHasher();
  const password = 'Secret123!';

  group('openspec/specs/auth/spec.md — Requirement: Хеш пароля', () {
    test('Scenario: Успешная запись хеша — '
        r'pbkdf2_sha256$100000$<salt>$<hash>, четыре поля', () async {
      final stored = await hasher.hashPassword(password);
      final parts = stored.split(r'$');

      expect(stored.startsWith(r'pbkdf2_sha256$100000$'), isTrue);
      expect(parts, hasLength(4));
      expect(parts[0], 'pbkdf2_sha256');
      expect(parts[1], '100000');
      expect(parts[2], endsWith('=='));
      expect(parts[3].endsWith('='), isTrue);
      expect(parts[3].endsWith('=='), isFalse);
      expect(_isStandardBase64(parts[2]), isTrue);
      expect(_isStandardBase64(parts[3]), isTrue);
      expect(base64.decode(parts[2]), hasLength(16));
      expect(base64.decode(parts[3]), hasLength(32));
      expect(stored.contains(password), isFalse);
    });

    test('одинаковые пароли дают разные строки из-за новой соли', () async {
      final first = await hasher.hashPassword(password);
      final second = await hasher.hashPassword(password);
      final firstSalt = first.split(r'$')[2];
      final secondSalt = second.split(r'$')[2];

      expect(first, isNot(second));
      expect(firstSalt, isNot(secondSalt));
      expect(
        await hasher.verify(password: password, storedHash: first),
        isTrue,
      );
      expect(
        await hasher.verify(password: password, storedHash: second),
        isTrue,
      );
    });

    test('верный пароль проходит проверку', () async {
      final stored = await hasher.hashPassword(password);

      expect(
        await hasher.verify(password: password, storedHash: stored),
        isTrue,
      );
    });

    test('неверный пароль не проходит проверку', () async {
      final stored = await hasher.hashPassword(password);

      expect(
        await hasher.verify(password: 'Wrong123!', storedHash: stored),
        isFalse,
      );
    });

    test(
      'проверка использует число итераций из строки, если оно больше 0',
      () async {
        const salt = <int>[
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          16,
        ];
        final algorithm = Pbkdf2(
          macAlgorithm: Hmac.sha256(),
          iterations: 1,
          bits: 256,
        );
        final key = await algorithm.deriveKeyFromPassword(
          password: password,
          nonce: salt,
        );
        final digest = await key.extractBytes();
        final stored = [
          'pbkdf2_sha256',
          '1',
          base64.encode(salt),
          base64.encode(digest),
        ].join(r'$');

        expect(
          await hasher.verify(password: password, storedHash: stored),
          isTrue,
        );
        expect(
          await hasher.verify(password: 'Wrong123!', storedHash: stored),
          isFalse,
        );
      },
    );

    test(
      'битый формат хеша возвращает false и не бросает исключение',
      () async {
        final broken = <String>[
          '',
          'nope',
          r'pbkdf2_sha256$100000$only-three',
          r'pbkdf2_sha256$100000$aa$bb$cc',
          r'pbkdf2$100000$AAAA$AAAA',
          r'PBKDF2_SHA256$100000$AAAA$AAAA',
          r'pbkdf2_sha256$0$AAAA$AAAA',
          r'pbkdf2_sha256$-1$AAAA$AAAA',
          r'pbkdf2_sha256$abc$AAAA$AAAA',
          r'pbkdf2_sha256$100000$!!!!$!!!!',
          r'pbkdf2_sha256$100000$$',
          r'pbkdf2_sha256$100000$YQ$YQ==',
          [
            'pbkdf2_sha256',
            '100000',
            '----AAAA----AAAA----AA==',
            '${'A' * 43}=',
          ].join(r'$'),
        ];

        for (final stored in broken) {
          expect(
            await hasher.verify(password: password, storedHash: stored),
            isFalse,
            reason: stored,
          );
        }
      },
    );

    test(
      'отклоняет iterations выше maxVerifyIterations без запуска изолята',
      () async {
        var runnerCalls = 0;
        Future<R> countingRunner<R>(FutureOr<R> Function() computation) async {
          runnerCalls++;
          return await computation();
        }

        final guardedHasher = PasswordHasher(isolateRunner: countingRunner);
        final salt = base64.encode(List<int>.filled(16, 1));
        final digest = base64.encode(List<int>.filled(32, 2));

        for (final tooMany in <int>[
          PasswordHasher.maxVerifyIterations + 1,
          2147483647,
        ]) {
          final stored = 'pbkdf2_sha256\$$tooMany\$$salt\$$digest';
          expect(
            await guardedHasher.verify(password: password, storedHash: stored),
            isFalse,
            reason: 'iterations=$tooMany must be rejected',
          );
        }
        expect(runnerCalls, 0);
      },
    );
  });

  group('openspec/specs/auth/spec.md — Requirement: Правила пароля', () {
    test('пароль хешируется без trim', () async {
      const spaced = ' Secret123';
      final stored = await hasher.hashPassword(spaced);

      expect(await hasher.verify(password: spaced, storedHash: stored), isTrue);
      expect(
        await hasher.verify(password: spaced.trim(), storedHash: stored),
        isFalse,
      );
    });

    test(
      'propagates injected isolateRunner failure deterministically',
      () async {
        Future<R> failingRunner<R>(FutureOr<R> Function() computation) {
          return Future<R>.error(IsolateSpawnException('spawn blocked'));
        }

        final failingHasher = PasswordHasher(isolateRunner: failingRunner);
        final validHash = await hasher.hashPassword(password);

        await expectLater(
          failingHasher.hashPassword(password),
          throwsA(isA<IsolateSpawnException>()),
        );
        await expectLater(
          failingHasher.verify(password: password, storedHash: validHash),
          throwsA(isA<IsolateSpawnException>()),
        );
      },
    );
  });
}

bool _isStandardBase64(String value) {
  return RegExp(r'^[A-Za-z0-9+/]*={0,2}$').hasMatch(value);
}
