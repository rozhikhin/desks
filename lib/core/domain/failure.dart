/// Common marker for operation failures.
///
/// `AuthFailure` and `KanbanFailure` implement this type.
/// Validation errors use `ValueFailure` and do not.
abstract interface class Failure;
