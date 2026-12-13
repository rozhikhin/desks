import 'package:desks/core/domain/failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'settings_failure.freezed.dart';

/// Typed failure for workspace user preferences operations.
///
/// Mapped 1-to-1 to Russian UI strings in `openspec/specs/settings/spec.md`.
@freezed
sealed class SettingsFailure with _$SettingsFailure implements Failure {
  const new _();

  const factory databaseFailure() = SettingsDatabaseFailure;
}
