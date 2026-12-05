// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board_detail_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardDetailEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent()';
}


}

/// @nodoc
class $BoardDetailEventCopyWith<$Res>  {
$BoardDetailEventCopyWith(BoardDetailEvent _, $Res Function(BoardDetailEvent) __);
}


/// Adds pattern-matching-related methods to [BoardDetailEvent].
extension BoardDetailEventPatterns on BoardDetailEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardDetailStarted value)?  started,TResult Function( BoardDetailCreateListRequested value)?  createListRequested,TResult Function( BoardDetailCreateCardRequested value)?  createCardRequested,TResult Function( BoardDetailListFailureCleared value)?  listFailureCleared,TResult Function( BoardDetailCardFailureCleared value)?  cardFailureCleared,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared(_that);case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardDetailStarted value)  started,required TResult Function( BoardDetailCreateListRequested value)  createListRequested,required TResult Function( BoardDetailCreateCardRequested value)  createCardRequested,required TResult Function( BoardDetailListFailureCleared value)  listFailureCleared,required TResult Function( BoardDetailCardFailureCleared value)  cardFailureCleared,}){
final _that = this;
switch (_that) {
case BoardDetailStarted():
return started(_that);case BoardDetailCreateListRequested():
return createListRequested(_that);case BoardDetailCreateCardRequested():
return createCardRequested(_that);case BoardDetailListFailureCleared():
return listFailureCleared(_that);case BoardDetailCardFailureCleared():
return cardFailureCleared(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardDetailStarted value)?  started,TResult? Function( BoardDetailCreateListRequested value)?  createListRequested,TResult? Function( BoardDetailCreateCardRequested value)?  createCardRequested,TResult? Function( BoardDetailListFailureCleared value)?  listFailureCleared,TResult? Function( BoardDetailCardFailureCleared value)?  cardFailureCleared,}){
final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared(_that);case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId ownerId,  UniqueId boardId)?  started,TResult Function( String title)?  createListRequested,TResult Function( UniqueId listId,  String title,  String description)?  createCardRequested,TResult Function()?  listFailureCleared,TResult Function()?  cardFailureCleared,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that.ownerId,_that.boardId);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that.title);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that.listId,_that.title,_that.description);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared();case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId ownerId,  UniqueId boardId)  started,required TResult Function( String title)  createListRequested,required TResult Function( UniqueId listId,  String title,  String description)  createCardRequested,required TResult Function()  listFailureCleared,required TResult Function()  cardFailureCleared,}) {final _that = this;
switch (_that) {
case BoardDetailStarted():
return started(_that.ownerId,_that.boardId);case BoardDetailCreateListRequested():
return createListRequested(_that.title);case BoardDetailCreateCardRequested():
return createCardRequested(_that.listId,_that.title,_that.description);case BoardDetailListFailureCleared():
return listFailureCleared();case BoardDetailCardFailureCleared():
return cardFailureCleared();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId ownerId,  UniqueId boardId)?  started,TResult? Function( String title)?  createListRequested,TResult? Function( UniqueId listId,  String title,  String description)?  createCardRequested,TResult? Function()?  listFailureCleared,TResult? Function()?  cardFailureCleared,}) {final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that.ownerId,_that.boardId);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that.title);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that.listId,_that.title,_that.description);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared();case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared();case _:
  return null;

}
}

}

/// @nodoc


class BoardDetailStarted implements BoardDetailEvent {
  const BoardDetailStarted({required this.ownerId, required this.boardId});
  

 final  UniqueId ownerId;
 final  UniqueId boardId;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailStartedCopyWith<BoardDetailStarted> get copyWith => _$BoardDetailStartedCopyWithImpl<BoardDetailStarted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailStarted&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.boardId, boardId) || other.boardId == boardId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,ownerId,boardId);
}

@override
String toString() {
    return 'BoardDetailEvent.started(ownerId: $ownerId, boardId: $boardId)';
}


}

/// @nodoc
abstract mixin class $BoardDetailStartedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailStartedCopyWith(BoardDetailStarted value, $Res Function(BoardDetailStarted) _then) = _$BoardDetailStartedCopyWithImpl;
@useResult
$Res call({
 UniqueId ownerId, UniqueId boardId
});




}
/// @nodoc
class _$BoardDetailStartedCopyWithImpl<$Res>
    implements $BoardDetailStartedCopyWith<$Res> {
  _$BoardDetailStartedCopyWithImpl(this._self, this._then);

  final BoardDetailStarted _self;
  final $Res Function(BoardDetailStarted) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? ownerId = null,Object? boardId = null,}) {
  return _then(BoardDetailStarted(
ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,boardId: null == boardId ? _self.boardId : boardId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

/// @nodoc


class BoardDetailCreateListRequested implements BoardDetailEvent {
  const BoardDetailCreateListRequested({required this.title});
  

 final  String title;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailCreateListRequestedCopyWith<BoardDetailCreateListRequested> get copyWith => _$BoardDetailCreateListRequestedCopyWithImpl<BoardDetailCreateListRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCreateListRequested&&(identical(other.title, title) || other.title == title));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title);
}

@override
String toString() {
    return 'BoardDetailEvent.createListRequested(title: $title)';
}


}

/// @nodoc
abstract mixin class $BoardDetailCreateListRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailCreateListRequestedCopyWith(BoardDetailCreateListRequested value, $Res Function(BoardDetailCreateListRequested) _then) = _$BoardDetailCreateListRequestedCopyWithImpl;
@useResult
$Res call({
 String title
});




}
/// @nodoc
class _$BoardDetailCreateListRequestedCopyWithImpl<$Res>
    implements $BoardDetailCreateListRequestedCopyWith<$Res> {
  _$BoardDetailCreateListRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailCreateListRequested _self;
  final $Res Function(BoardDetailCreateListRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? title = null,}) {
  return _then(BoardDetailCreateListRequested(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailCreateCardRequested implements BoardDetailEvent {
  const BoardDetailCreateCardRequested({required this.listId, required this.title, required this.description});
  

 final  UniqueId listId;
 final  String title;
 final  String description;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailCreateCardRequestedCopyWith<BoardDetailCreateCardRequested> get copyWith => _$BoardDetailCreateCardRequestedCopyWithImpl<BoardDetailCreateCardRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCreateCardRequested&&(identical(other.listId, listId) || other.listId == listId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description));
}


@override
int get hashCode {
    return Object.hash(runtimeType,listId,title,description);
}

@override
String toString() {
    return 'BoardDetailEvent.createCardRequested(listId: $listId, title: $title, description: $description)';
}


}

/// @nodoc
abstract mixin class $BoardDetailCreateCardRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailCreateCardRequestedCopyWith(BoardDetailCreateCardRequested value, $Res Function(BoardDetailCreateCardRequested) _then) = _$BoardDetailCreateCardRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId listId, String title, String description
});




}
/// @nodoc
class _$BoardDetailCreateCardRequestedCopyWithImpl<$Res>
    implements $BoardDetailCreateCardRequestedCopyWith<$Res> {
  _$BoardDetailCreateCardRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailCreateCardRequested _self;
  final $Res Function(BoardDetailCreateCardRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? listId = null,Object? title = null,Object? description = null,}) {
  return _then(BoardDetailCreateCardRequested(
listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailListFailureCleared implements BoardDetailEvent {
  const BoardDetailListFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailListFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.listFailureCleared()';
}


}




/// @nodoc


class BoardDetailCardFailureCleared implements BoardDetailEvent {
  const BoardDetailCardFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCardFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.cardFailureCleared()';
}


}




// dart format on
