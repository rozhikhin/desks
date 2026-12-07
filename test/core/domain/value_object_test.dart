import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:trello_clone/core/domain/failure.dart';
import 'package:trello_clone/core/domain/value_failure.dart';
import 'package:trello_clone/core/domain/value_object.dart';

void main() {
  group('openspec/project.md — Данные и валидация — ValueObject', () {
    const validText = 'ok';
    const valid = _Probe(Right(validText));
    const same = _Probe(Right(validText));
    const other = _Probe(Right('other'));
    const failure = ValueFailure.empty(failedValue: '');
    const invalid = _Probe(Left(failure));
    const sameInvalid = _Probe(Left(failure));

    test('Scenario: isValid() истинен для Right и ложен для Left', () {
      expect(valid.isValid(), isTrue);
      expect(invalid.isValid(), isFalse);
    });

    test('Scenario: getOrCrash() возвращает значение для Right', () {
      expect(valid.getOrCrash(), validText);
    });

    test('Scenario: getOrCrash() бросает UnexpectedValueError для Left', () {
      expect(
        invalid.getOrCrash,
        throwsA(
          isA<UnexpectedValueError<String>>()
              .having((error) => error.valueFailure, 'valueFailure', failure)
              .having(
                (error) => error.toString(),
                'toString',
                'UnexpectedValueError($failure)',
              ),
        ),
      );
    });

    test('Scenario: одинаковые значения равны по == и hashCode', () {
      expect(valid, same);
      expect(valid.hashCode, same.hashCode);
      expect(invalid, sameInvalid);
      expect(invalid.hashCode, sameInvalid.hashCode);
      expect(valid, isNot(equals(other)));
      expect(valid, isNot(equals(invalid)));
      expect(valid, isNot(equals(const _OtherProbe(Right(validText)))));
      expect(valid.toString(), 'ValueObject(${valid.value})');
    });
  });

  group('openspec/project.md — Доменные ошибки — типизированные значения', () {
    test('Scenario: Failure — общий маркер', () {
      expect(const _MarkerFailure(), isA<Failure>());
    });

    test('Scenario: общие варианты ValueFailure', () {
      const empty = ValueFailure.empty(failedValue: '');
      const tooShort = ValueFailure.tooShort(failedValue: 'ab', minLength: 8);
      const tooLong = ValueFailure.exceedingLength(
        failedValue: 'x',
        maxLength: 1,
      );
      const format = ValueFailure.invalidFormat(failedValue: 'bad');
      const value = ValueFailure.invalidValue(failedValue: 0);
      const id = ValueFailure.invalidUniqueId(failedValue: 'nope');

      expect(empty, const ValueFailure.empty(failedValue: ''));
      expect(
        tooShort,
        const ValueFailure.tooShort(failedValue: 'ab', minLength: 8),
      );
      expect(
        tooLong,
        const ValueFailure.exceedingLength(failedValue: 'x', maxLength: 1),
      );
      expect(format, const ValueFailure.invalidFormat(failedValue: 'bad'));
      expect(value, const ValueFailure.invalidValue(failedValue: 0));
      expect(id, const ValueFailure.invalidUniqueId(failedValue: 'nope'));
      expect(empty, isNot(equals(tooShort)));
      expect(tooLong, isNot(equals(format)));
      expect(value, isNot(equals(id)));
    });
  });
}

final class _Probe extends ValueObject<String> {
  const new(this.value);

  @override
  final Either<ValueFailure, String> value;
}

final class _OtherProbe extends ValueObject<String> {
  const new(this.value);

  @override
  final Either<ValueFailure, String> value;
}

final class _MarkerFailure implements Failure {
  const new();
}
