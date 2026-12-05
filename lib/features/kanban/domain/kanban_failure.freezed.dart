// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'kanban_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$KanbanFailure {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is KanbanFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure()';
}


}

/// @nodoc
class $KanbanFailureCopyWith<$Res>  {
$KanbanFailureCopyWith(KanbanFailure _, $Res Function(KanbanFailure) __);
}


/// Adds pattern-matching-related methods to [KanbanFailure].
extension KanbanFailurePatterns on KanbanFailure {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( EmptyTitle value)?  emptyTitle,TResult Function( TitleTooLong value)?  titleTooLong,TResult Function( DescriptionTooLong value)?  descriptionTooLong,TResult Function( InvalidColor value)?  invalidColor,TResult Function( BoardNotFound value)?  boardNotFound,TResult Function( ListNotFound value)?  listNotFound,TResult Function( CardNotFound value)?  cardNotFound,TResult Function( DatabaseFailure value)?  databaseFailure,required TResult orElse(),}){
final _that = this;
switch (_that) {
case EmptyTitle() when emptyTitle != null:
return emptyTitle(_that);case TitleTooLong() when titleTooLong != null:
return titleTooLong(_that);case DescriptionTooLong() when descriptionTooLong != null:
return descriptionTooLong(_that);case InvalidColor() when invalidColor != null:
return invalidColor(_that);case BoardNotFound() when boardNotFound != null:
return boardNotFound(_that);case ListNotFound() when listNotFound != null:
return listNotFound(_that);case CardNotFound() when cardNotFound != null:
return cardNotFound(_that);case DatabaseFailure() when databaseFailure != null:
return databaseFailure(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( EmptyTitle value)  emptyTitle,required TResult Function( TitleTooLong value)  titleTooLong,required TResult Function( DescriptionTooLong value)  descriptionTooLong,required TResult Function( InvalidColor value)  invalidColor,required TResult Function( BoardNotFound value)  boardNotFound,required TResult Function( ListNotFound value)  listNotFound,required TResult Function( CardNotFound value)  cardNotFound,required TResult Function( DatabaseFailure value)  databaseFailure,}){
final _that = this;
switch (_that) {
case EmptyTitle():
return emptyTitle(_that);case TitleTooLong():
return titleTooLong(_that);case DescriptionTooLong():
return descriptionTooLong(_that);case InvalidColor():
return invalidColor(_that);case BoardNotFound():
return boardNotFound(_that);case ListNotFound():
return listNotFound(_that);case CardNotFound():
return cardNotFound(_that);case DatabaseFailure():
return databaseFailure(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( EmptyTitle value)?  emptyTitle,TResult? Function( TitleTooLong value)?  titleTooLong,TResult? Function( DescriptionTooLong value)?  descriptionTooLong,TResult? Function( InvalidColor value)?  invalidColor,TResult? Function( BoardNotFound value)?  boardNotFound,TResult? Function( ListNotFound value)?  listNotFound,TResult? Function( CardNotFound value)?  cardNotFound,TResult? Function( DatabaseFailure value)?  databaseFailure,}){
final _that = this;
switch (_that) {
case EmptyTitle() when emptyTitle != null:
return emptyTitle(_that);case TitleTooLong() when titleTooLong != null:
return titleTooLong(_that);case DescriptionTooLong() when descriptionTooLong != null:
return descriptionTooLong(_that);case InvalidColor() when invalidColor != null:
return invalidColor(_that);case BoardNotFound() when boardNotFound != null:
return boardNotFound(_that);case ListNotFound() when listNotFound != null:
return listNotFound(_that);case CardNotFound() when cardNotFound != null:
return cardNotFound(_that);case DatabaseFailure() when databaseFailure != null:
return databaseFailure(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  emptyTitle,TResult Function()?  titleTooLong,TResult Function()?  descriptionTooLong,TResult Function()?  invalidColor,TResult Function()?  boardNotFound,TResult Function()?  listNotFound,TResult Function()?  cardNotFound,TResult Function()?  databaseFailure,required TResult orElse(),}) {final _that = this;
switch (_that) {
case EmptyTitle() when emptyTitle != null:
return emptyTitle();case TitleTooLong() when titleTooLong != null:
return titleTooLong();case DescriptionTooLong() when descriptionTooLong != null:
return descriptionTooLong();case InvalidColor() when invalidColor != null:
return invalidColor();case BoardNotFound() when boardNotFound != null:
return boardNotFound();case ListNotFound() when listNotFound != null:
return listNotFound();case CardNotFound() when cardNotFound != null:
return cardNotFound();case DatabaseFailure() when databaseFailure != null:
return databaseFailure();case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  emptyTitle,required TResult Function()  titleTooLong,required TResult Function()  descriptionTooLong,required TResult Function()  invalidColor,required TResult Function()  boardNotFound,required TResult Function()  listNotFound,required TResult Function()  cardNotFound,required TResult Function()  databaseFailure,}) {final _that = this;
switch (_that) {
case EmptyTitle():
return emptyTitle();case TitleTooLong():
return titleTooLong();case DescriptionTooLong():
return descriptionTooLong();case InvalidColor():
return invalidColor();case BoardNotFound():
return boardNotFound();case ListNotFound():
return listNotFound();case CardNotFound():
return cardNotFound();case DatabaseFailure():
return databaseFailure();}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  emptyTitle,TResult? Function()?  titleTooLong,TResult? Function()?  descriptionTooLong,TResult? Function()?  invalidColor,TResult? Function()?  boardNotFound,TResult? Function()?  listNotFound,TResult? Function()?  cardNotFound,TResult? Function()?  databaseFailure,}) {final _that = this;
switch (_that) {
case EmptyTitle() when emptyTitle != null:
return emptyTitle();case TitleTooLong() when titleTooLong != null:
return titleTooLong();case DescriptionTooLong() when descriptionTooLong != null:
return descriptionTooLong();case InvalidColor() when invalidColor != null:
return invalidColor();case BoardNotFound() when boardNotFound != null:
return boardNotFound();case ListNotFound() when listNotFound != null:
return listNotFound();case CardNotFound() when cardNotFound != null:
return cardNotFound();case DatabaseFailure() when databaseFailure != null:
return databaseFailure();case _:
  return null;

}
}

}

/// @nodoc


class EmptyTitle extends KanbanFailure {
  const EmptyTitle(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is EmptyTitle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.emptyTitle()';
}


}




/// @nodoc


class TitleTooLong extends KanbanFailure {
  const TitleTooLong(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TitleTooLong);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.titleTooLong()';
}


}




/// @nodoc


class DescriptionTooLong extends KanbanFailure {
  const DescriptionTooLong(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DescriptionTooLong);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.descriptionTooLong()';
}


}




/// @nodoc


class InvalidColor extends KanbanFailure {
  const InvalidColor(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidColor);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.invalidColor()';
}


}




/// @nodoc


class BoardNotFound extends KanbanFailure {
  const BoardNotFound(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardNotFound);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.boardNotFound()';
}


}




/// @nodoc


class ListNotFound extends KanbanFailure {
  const ListNotFound(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ListNotFound);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.listNotFound()';
}


}




/// @nodoc


class CardNotFound extends KanbanFailure {
  const CardNotFound(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CardNotFound);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.cardNotFound()';
}


}




/// @nodoc


class DatabaseFailure extends KanbanFailure {
  const DatabaseFailure(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KanbanFailure.databaseFailure()';
}


}




// dart format on
