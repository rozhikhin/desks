import 'package:desks/core/domain/unique_id.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'today_board_event.freezed.dart';

/// Inputs for the virtual «Сегодня» board screen (`/boards/today`).
@freezed
sealed class TodayBoardEvent with _$TodayBoardEvent {
  /// Subscribes to the reactive Today projection and user preferences for
  /// [ownerId].
  const factory started(UniqueId ownerId) = TodayBoardStarted;
}
