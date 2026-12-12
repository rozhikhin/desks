import 'package:desks/core/domain/unique_id.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'boards_event.freezed.dart';

/// Inputs for the board-list screen.
@freezed
sealed class BoardsEvent with _$BoardsEvent {
  /// Subscribes to the boards of [ownerId].
  const factory started(UniqueId ownerId) = BoardsStarted;
}
